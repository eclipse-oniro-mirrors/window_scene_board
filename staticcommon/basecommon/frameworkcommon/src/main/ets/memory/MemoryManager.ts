/*
 * Copyright (c) Huawei Device Co., Ltd. 2024-2025. All rights reserved.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
import { AnimateToScheduleUtils, CheckEmptyUtils, LogDomain, Logger } from '@ohos/basicutils';
import { DebugCommand, DebugCommandManager, EventConstants, ViewController,
  ViewManagerPolicy,
  ViewType } from '@ohos/frameworkwrapper';
import { TrimLevel } from '@ohos/frameworkwrapper';
import { viewMgrPolicy } from '@ohos/frameworkwrapper';
import type { StrategyFactory } from './StrategyFactory';
import { MemoryMonitor } from './MemoryMonitor';
import type { SCBUnlockTransitionController } from '@ohos/windowscene';
import { SCBTransitionManager } from '@ohos/windowscene';
import type { GcDecider } from './GcDecider';
import { SCBSceneSessionManager } from '@ohos/windowscene';
import { ResUtils } from '@ohos/windowscene';
import { notificationSubscribe } from '@kit.NotificationKit';
import { commonEventManager, systemParameter } from '@kit.BasicServicesKit';
import deviceInfo from '@ohos.deviceInfo';
import lazy { GridLayoutMemoryOptimizer } from './MemoryOptimizer';
import lazy { AbilityConstant } from '@kit.AbilityKit';

const TAG = 'MemoryManager';
const log: Logger = Logger.getLogHelper(LogDomain.SCB);
const DEFAULT_TRIM_INTERVAL: number = 15 * 1000;
const MIN_APP_COUNT: number = 30;
const TEST_END_TIMEOUT: number = 4 * 3600 * 1000;
export const IS_IN_TEST_END_PHRASE = 'isInTestEndPhrase';
const RECLAIM_RETRY_TIMES: number = 5;
const RECLAIM_RETRY_INTERVAL: number = 2000;

const DEVICES_NOT_SUPPORTED: Set<string> = new Set();

/**
 * 用于选择视图回收等级和 GC 策略的触发场景。
 */
export enum TrimScene {
  CLEAR_MISSION_FULL = 0,
  CLEAR_MISSION = 1,
  LOCK_SCREEN = 2,
  GESTURE_HOME = 3,
  OPEN_APP = 4,
  LOCK_SCREEN_SLEEP = 5,
  MEMORY_LEVEL = 6,
}

/**
 * 按场景分发内存回收请求，并协调视图回收和 GC 监控。
 *
 * @since 2023-11-03
 */
export class MemoryManager {
  private static sInstance: MemoryManager | null = null;

  private initFinished: boolean = false;

  private isStaticMemoryScene: boolean = false;

  private isFullGcMemoryScene: boolean = false;

  private isDebugScene: boolean = false;

  /**
   * 按场景、视图类型两级索引的默认回收等级。
   */
  private trimStrategyMap: Map<TrimScene, Map<ViewType | string, TrimLevel>> =
    new Map<TrimScene, Map<ViewType | string, TrimLevel>>();

  /**
   * 仅为需要在回收后采样的场景配置 GC 决策器。
   */
  private gcStrategyMap: Map<TrimScene, GcDecider> = new Map<TrimScene, GcDecider>();

  /**
   * 各场景上次通过限频检查的时间戳，单位为毫秒。
   */
  private lastTrimTimeMap: Map<TrimScene, number> = new Map<TrimScene, number>();

  private bundleNameList: Array<string> = [];

  private endTimeout: number = NaN;

  /**
   * 上次因主题变化上报回收请求的时间戳，单位为毫秒。
   */
  private lastReclaimTime: number = -1;

  private eventSubscriber: commonEventManager.CommonEventSubscriber | undefined = undefined;

  private unLockController: SCBUnlockTransitionController = {
    name: 'MemoryManagerUnLockController',
    onLock: (): void => {
      log.showDebug(TAG, 'on Locked');
      this.dispatchTrimMemory(TrimScene.LOCK_SCREEN);
    },
    onUnlock: (): void => {
      log.showDebug(TAG, 'on unLocked');
    }
  };

  private notificationSubscribe: notificationSubscribe.NotificationSubscriber = {
    onEnabledNotificationChanged: (enableData: notificationSubscribe.EnabledNotificationCallbackData) =>
      this.onEnabledNotificationChanged(enableData)
  };

  private constructor() {
    notificationSubscribe.subscribe(this.notificationSubscribe);
    this.registerDebug();
    this.changeIsInEnd(false);
  }

  /**
   * 首次访问时创建管理器并注册通知订阅和调试命令。
   *
   * @returns 进程内共享的内存管理器。
   */
  public static getInstance(): MemoryManager {
    if (MemoryManager.sInstance === null) {
      MemoryManager.sInstance = new MemoryManager();
    }
    return MemoryManager.sInstance;
  }

  /**
   * 按清理最近任务的场景请求回收内存。
   */
  public notifyClearRecentMissions(): void {
    this.dispatchTrimMemory(TrimScene.CLEAR_MISSION);
  }

  /**
   * 按应用启动场景请求回收内存。
   */
  public notifyClearOpenApp(): void {
    this.dispatchTrimMemory(TrimScene.OPEN_APP);
  }

  /**
   * 设置全量 GC 场景标记，再按灭屏场景请求回收内存。
   */
  public notifyClearScreenOff(): void {
    this.isFullGcMemoryScene = true;
    this.dispatchTrimMemory(TrimScene.LOCK_SCREEN_SLEEP);
  }

  /**
   * 在工厂有效时加载两类策略，并标记初始化完成。
   *
   * @param factory 提供视图回收等级和 GC 决策器的策略工厂。
   */
  private initStrategyMaps(factory: StrategyFactory): void {
    if (!factory) {
      log.showInfo(TAG, 'initStrategyMaps -> factory is invalid.');
      return;
    }
    factory.intTrimStrategyMap(this.trimStrategyMap);
    factory.intGcStrategyMap(this.gcStrategyMap);
    this.initFinished = true;
  }

  /**
   * 加载内存策略并注册锁屏状态回调。
   *
   * @param factory 当前产品使用的策略工厂。
   */
  public initManager(factory: StrategyFactory): void {
    this.initStrategyMaps(factory);
    this.initCallback();
  }

  /**
   * 检查策略表是否曾完成初始化。
   *
   * @returns 初始化标记，调用 unInitManager 后仍保留原值。
   */
  public isInitFinished(): boolean {
    return this.initFinished;
  }

  /**
   * 读取缓存的静态内存状态。
   *
   * @returns 已设置静态内存场景标记时返回 true。
   */
  public checkIsStaticMemoryScene(): boolean {
    return this.isStaticMemoryScene;
  }

  /**
   * 查询 GC 控制器用于调度额外回收任务的场景标记。
   *
   * @returns 已设置全量 GC 场景标记时返回 true。
   */
  public isFullMemoryScene(): boolean {
    return this.isFullGcMemoryScene;
  }

  /**
   * 清空回收时间记录和策略表，并注销锁屏状态回调。
   */
  public unInitManager(): void {
    if (!this.initFinished) {
      return;
    }
    this.lastTrimTimeMap.clear();
    this.trimStrategyMap.clear();
    this.gcStrategyMap.clear();
    this.unInitCallback();
  }

  /**
   * 注册锁屏时触发内存回收的控制器。
   */
  private initCallback(): void {
    SCBTransitionManager.getInstance().registerUnlockTransitionController(this.unLockController, true);
  }

  /**
   * 注销初始化时注册的锁屏状态控制器。
   */
  private unInitCallback(): void {
    SCBTransitionManager.getInstance().unRegisterUnlockTransitionController(this.unLockController, true);
  }

  /**
   * 按场景独立限制回收频率。未达到最小间隔的请求不会更新时间戳。
   *
   * @param trimScene 需要检查上次回收时间的场景。
   * @returns 已达到最小间隔并更新时间戳时返回 true。
   */
  private checkAndRefreshLastTrimTime(trimScene: TrimScene): boolean {
    let currentTime: number = Date.now();
    let lastTime: number = this.lastTrimTimeMap.get(trimScene) ?? 0;
    if (currentTime - lastTime < DEFAULT_TRIM_INTERVAL) {
      log.showDebug(TAG, `checkLastTrimTimeInterval -> trim too often, lastTrimTime:${lastTime}`);
      return false;
    }
    this.lastTrimTimeMap.set(trimScene, currentTime);
    return true;
  }

  /**
   * 刷新应用列表。
   *
   * @param isStaticMemoryScene
   */
  public updateStaticMemoryScene(isStaticMemoryScene?: boolean): void {
  }

  /**
   * 优先读取物理版本号，读取结果为空时使用设备显示版本号。
   *
   * @returns 版本号前三个字符不在排除集合中时返回 true。
   */
  public isDeviceSupported(): boolean {
    let displayVersion: string = '';
    displayVersion = systemParameter.getSync('const.build.ver.physical', '');
    if (!displayVersion) {
      displayVersion = deviceInfo.displayVersion;
    }
    // 设备类型关键字
    let prefix: string = displayVersion.substring(0, 3);
    let result = !DEVICES_NOT_SUPPORTED.has(prefix);
    log.showInfo(TAG, `isDeviceSupported: ${result}`);
    return result;
  }

  /**
   * 按场景限频并通知已配置的视图回收内存，随后按需触发一次 GC 监控。
   *
   * @param trimScene 用于查找视图和 GC 策略的场景。
   * @param memoryLevel 可选的系统内存水位，映射成功时覆盖各视图的默认回收等级。
   */
  private dispatchTrimMemory(trimScene: TrimScene, memoryLevel?: AbilityConstant.MemoryLevel): void {
    log.showWarn(TAG, `dispatchTrimMemory -> handle trim by scene:${TrimScene[trimScene]}, memoryLevel:${memoryLevel}`);
    if (!this.initFinished) {
      log.showWarn(TAG, 'dispatchTrimMemory -> manager not init.');
      return;
    }
    let levelMap: Map<ViewType | string, TrimLevel> | undefined = this.trimStrategyMap.get(trimScene);
    if (!levelMap || levelMap.size === 0) {
      log.showWarn(TAG, 'dispatchTrimMemory -> trim strategy not found.');
      return;
    }
    if (!this.checkAndRefreshLastTrimTime(trimScene)) {
      log.showWarn(TAG, 'dispatchTrimMemory -> checkAndRefreshLastTrimTime fail');
      return;
    }

    const priorityTrimLevel: TrimLevel | undefined = this.getTrimLevelByMemoryLevel(memoryLevel);
    levelMap.forEach((level: TrimLevel, viewType: ViewType | string) => {
      let controller: ViewController = viewMgrPolicy.getViewController(viewType);
      if (!controller) {
        log.showInfo(TAG, `dispatchTrimMemory -> controller not found, viewType:${ViewType[viewType]}.`);
        return;
      }
      controller.onTrimMemory(priorityTrimLevel ?? level, `scene:${TrimScene[trimScene].toString()}`);
    })
    if (this.gcStrategyMap.has(trimScene)) {
      // 仅对配置了 GC 策略的场景触发一次采样。
      let decider: GcDecider | undefined = this.gcStrategyMap.get(trimScene);
      log.showDebug(TAG, `dispatchTrimMemory -> handle trim by decider:${decider?.toString()}.`);
      MemoryMonitor.getInstance().trimMonitorOnce(`trimeScene:${TrimScene[trimScene]}`, decider);
    }
  }

  /**
   * 将系统内存水位映射为视图回收等级。
   *
   * @param level 应用收到的内存水位，可能未提供。
   * @returns 用于覆盖默认策略的等级，无匹配项时返回 undefined。
   */
  private getTrimLevelByMemoryLevel(level: AbilityConstant.MemoryLevel | undefined): TrimLevel | undefined {
    switch (level) {
      case AbilityConstant.MemoryLevel.MEMORY_LEVEL_MODERATE:
        return TrimLevel.LIGHT;
      case AbilityConstant.MemoryLevel.MEMORY_LEVEL_LOW:
        return TrimLevel.COMPLETE;
      case AbilityConstant.MemoryLevel.MEMORY_LEVEL_CRITICAL:
        return TrimLevel.CRITICAL;
      default:
        return undefined;
    }
  }

  /**
   * 判断可见视图是否应跳过完全回收。
   *
   * @param controller 用于判断视图可见性的控制器。
   * @param trimScene 请求回收的场景。
   * @returns 视图可见且场景不是全量任务清理时返回 true。
   */
  private isCompleteTriDisabled(controller: ViewController, trimScene: TrimScene): boolean {
    if (!controller.isShowing()) {
      return false;
    }
    return trimScene !== TrimScene.CLEAR_MISSION_FULL;
  }

  /**
   * 接收通知开关变化事件。
   *
   * @param enableData 通知订阅端上报的开关信息。
   */
  private onEnabledNotificationChanged(enableData: notificationSubscribe.EnabledNotificationCallbackData): void {
  }

  /**
   * 协调网格布局的优化与恢复。
   */
  public readonly gridLayoutOptimizer: GridLayoutMemoryOptimizer = new GridLayoutMemoryOptimizer();

  /**
   * 同步更新 AppStorage 状态。
   *
   * @param targetVal 为 true 时请求启动优化，为 false 时结束优化。
   */
  private changeIsInEnd(targetVal: boolean): void {
    AppStorage.setOrCreate<boolean>(IS_IN_TEST_END_PHRASE, targetVal);
    if (targetVal) {
      this.gridLayoutOptimizer.start();
    } else {
      this.gridLayoutOptimizer.end();
    }
  }

  /**
   * 注册控制 HiDumper 命令。
   */
  private registerDebug(): void {
    const debugCommand: DebugCommand[] = [
      {
        cmdName: 'isInEnd',
        callback: (args: Array<string>): string => {
          try {
            let bool: boolean = JSON.parse(args.join(''));
            this.changeIsInEnd(Boolean(bool));
            return `set to ${bool}`;
          } catch (error) {
            log.showWarn(TAG, `set isInEnd failed, code:${error?.code} msg:${error?.message}`);
            return 'set failed';
          }
        }
      },
      {
        cmdName: 'trimMemory',
        callback: (args: Array<string>): string => {
          try {
            let params: number[] = args.map(Number);
            this.dispatchTrimMemory(params[0] as TrimScene, params[1] as AbilityConstant.MemoryLevel);
            return `trim success`;
          } catch (error) {
            log.showWarn(TAG, `trimMemory failed, code:${error?.code} msg:${error?.message}`);
            return 'failed';
          }
        }
      },
      {
        cmdName: 'isDebug',
        callback: (args: Array<string>): string => {
          try {
            let bool: boolean = JSON.parse(args.join(''));
            this.isDebugScene = Boolean(bool);
            return `set to ${bool}`;
          } catch (error) {
            log.showWarn(TAG, `set isDebug failed, code:${error?.code} msg:${error?.message}`);
            return 'set failed';
          }
        }
      },
      {
        cmdName: 'enableOptimizer',
        callback: (args: Array<string>): string => {
          try {
            let enable: boolean = Boolean(JSON.parse(args.join('')));
            this.gridLayoutOptimizer.setEnable(enable);
            return enable ? 'enabled optimizer' : 'disabled optimizer';
          } catch (error) {
            log.showWarn(TAG, `enableOptimizer failed, code:${error?.code} msg:${error?.message}`);
            return 'enableOptimizer failed';
          }
        }
      },
      {
        cmdName: 'setStaticMemory',
        callback: (args: Array<string>): string => {
          try {
            let enable: boolean = Boolean(JSON.parse(args.join('')));
            this.isStaticMemoryScene = enable;
            return `set to ${enable} success`;
          } catch (error) {
            log.showWarn(TAG, `setStaticMemory failed, code:${error?.code} msg:${error?.message}`);
            return 'failed';
          }
        }
      }
    ];
    DebugCommandManager.getInstance().register(TAG, debugCommand);
  }

  /**
   * 创建应用资源变更事件订阅者，用于在主题切换后请求回收。
   */
  reclaimInThemeChange(): void {
    const subscribeInfo: commonEventManager.CommonEventSubscribeInfo = {
      events: ['usual.event.BUNDLE_RESOURCES_CHANGED']
    };
    try {
      commonEventManager.createSubscriber(subscribeInfo, (err, commonEventSubscriber) => {
        if (err || CheckEmptyUtils.isEmpty(commonEventSubscriber)) {
          log.showWarn(TAG, 'Failed to create subscriber: EVENT_BUNDLE_RESOURCES_CHANGED');
          return;
        }
        log.showInfo(TAG, 'Success to create subscriber: EVENT_BUNDLE_RESOURCES_CHANGED');
        this.eventSubscriber = commonEventSubscriber;
        this.subScribeThemeChange();
      });
    } catch (err) {
      log.showWarn(TAG, `Failed to create subscriber: ${err}`);
    }
  }

  /**
   * 忽略异常事件，并根据上次调用上报接口的时间限制回收频率。
   */
  private subScribeThemeChange(): void {
    commonEventManager.subscribe(this.eventSubscriber, async (err, eventData): Promise<void> => {
      log.showInfo(TAG, 'receive: EVENT_BUNDLE_RESOURCES_CHANGED');
      if (err && err.code !== 0) {
        log.showWarn(TAG, `Can't handle common event, err: ${err.message}`);
        return;
      }
      let current = Date.now();
      if ((current - this.lastReclaimTime) < 5000) {
        log.showInfo(TAG, 'reclaim too frequent');
        return;
      }
      this.tryReclaim();
    });
  }

  /**
   * 定时检查导航手势，手势结束后上报回收请求，达到重试上限后停止检查。
   */
  private tryReclaim(): void {
    let retry_times = 0;
    let intervalId = setInterval(() => {
      let isInNav: boolean = AppStorage.get<boolean>('isInNavBarGesture') as boolean;
      log.showInfo(TAG, `isInGesture is ${isInNav}`);
      if (!isInNav) {
        AnimateToScheduleUtils.reportReclaimMem();
        this.lastReclaimTime = Date.now();
        clearInterval(intervalId);
      } else {
        retry_times++;
        if (retry_times >= RECLAIM_RETRY_TIMES) {
          clearInterval(intervalId);
        }
      }
    }, RECLAIM_RETRY_INTERVAL);
  }

  /**
   * 通过内存水位场景分发应用收到的内存通知。
   *
   * @param level 用于选择回收等级的系统内存水位。
   */
  public handleMemoryLevel(level: AbilityConstant.MemoryLevel): void {
    this.dispatchTrimMemory(TrimScene.MEMORY_LEVEL, level);
  }
}