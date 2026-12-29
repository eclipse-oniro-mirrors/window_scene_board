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
import { AnimateToScheduleUtils } from '@ohos/basicutils';
import { LogDomain, Logger } from '@ohos/basicutils';
import { Trace } from '@ohos/basicutils';
import { MemoryManager } from './MemoryManager';
import { IconResourceManager, ResourceManager } from '@ohos/frameworkwrapper';
import { IS_IN_END } from '../TsIndex';

const TAG = 'GcController';
const log: Logger = Logger.getLogHelper(LogDomain.SCB);
const STATIC_GC_INTERVAL = 3000;
export const DELAY_GC_TIMEOUT: number = 1000;
/** 周期回收请求的间隔，单位为毫秒。 */
const STATIC_SCENE_RECLAIM_INTERVAL: number = 30 * 1000;

/**
 * 需要推迟 GC 请求的动画场景位标记。
 */
export enum AnimatorScene {
  // 空场景
  FREE = 0,

  // 解锁动画场景
  UNLOCK = 1 << 0,

  // 应用打开场景
  OPEN_APP = 1 << 1,
}

declare class ArkTools {
  static forceFullGC(): void;
  static hintGC(): void;
}

/**
 * 在动画期间推迟 GC 请求，并按内存场景调度额外回收任务。
 *
 * @since 2023-11-04
 */
export class GcController {
  private static mInstance: GcController;

  /**
   * 当前推迟 GC 的动画标记，多个场景可同时生效。
   */
  private currentScene: AnimatorScene = AnimatorScene.FREE;

  /**
   * 延迟重试 GC 请求的定时器标识。
   */
  private gcTaskId: number | null = null;

  /**
   * 超时后统一清除所有动画标记的定时器标识。
   */
  private restoreTaskId: number | null = null;

  /**
   * 周期回收定时器标识，值为 0 时表示没有记录活动定时器。
   */
  private intervalId: number = 0;

  private closeTimerInfo: Array<string> = [];

  /**
   * 首次访问时创建 GC 控制器。
   *
   * @returns 通过 globalThis 共享的控制器。
   */
  static getInstance(): GcController {
    if (globalThis.GcController == null) {
      globalThis.GcController = new GcController();
    }
    return globalThis.GcController;
  }

  /**
   * 空闲时立即尝试发送 GC 提示，动画期间延迟重试。
   *
   * @param reason 重试时沿用的请求原因。
   * @returns 立即尝试时返回 true，延迟重试时返回 false。
   */
  public requestGcTask(reason: string): boolean {
    log.showInfo(TAG, `requestGcTask -> reason:${reason}, currentScene:${this.currentScene}`);
    if (this.currentScene === AnimatorScene.FREE) {
      this.triGc(reason);
      return true;
    }
    if (this.gcTaskId !== null) {
      clearTimeout(this.gcTaskId);
    }
    this.gcTaskId = setTimeout(() => {
      this.requestGcTask(reason);
      this.gcTaskId = null;
    }, DELAY_GC_TIMEOUT);
    return false;
  }

  /**
   * 追加动画标记，并重置用于清除全部标记的共用超时定时器。
   *
   * @param scene 需要推迟 GC 的动画场景。
   */
  public delayGcTask(scene: AnimatorScene): void {
    this.currentScene |= scene;
    if (this.restoreTaskId !== null) {
      clearTimeout(this.restoreTaskId);
    }
    this.restoreTaskId = setTimeout(() => {
      this.currentScene = AnimatorScene.FREE;
      this.restoreTaskId = null;
    }, DELAY_GC_TIMEOUT);
  }

  /**
   * 仅清除指定的动画标记，已安排的重试仍按原时间执行。
   *
   * @param scene 不再需要推迟 GC 的动画场景。
   */
  public restoreGcTask(scene: AnimatorScene): void {
    this.currentScene &= ~scene;
  }

  /**
   * 读取当前用于推迟 GC 的动画标记。
   *
   * @returns 活动场景的位掩码，无活动场景时为 FREE。
   */
  public getCurrentScene(): AnimatorScene {
    return this.currentScene;
  }

  /**
   * 跳过动画检查直接发送 GC 提示，全量 GC 场景下额外调度回收任务。
   *
   * @param reason 日志中记录的 GC 触发原因。
   */
  triGc(reason: string): void {
    log.showInfo(TAG, `triGc -> start forceFullGC, reason:${reason}`);
    const startTime: number = Date.now();
    const isFullGcScene: boolean = MemoryManager.getInstance().isFullMemoryScene();
    // const isMemoryScene: boolean = MemoryUtils.isMemoryScene() || isFullGcScene;
    const isMemoryScene: boolean = isFullGcScene;
    Trace.start(`${TAG}_triGc`);
    try {
      // 全量 GC 场景下，发送 GC 提示后额外安排内存回收。
      if (isMemoryScene) {
        ArkTools.hintGC();
        this.reportDelayReclaimIfNeed(isFullGcScene);
      } else {
        ArkTools.hintGC();
      }
    } catch (error) {
      log.showError(TAG, `triGc -> gc error, isMemoryScene:${isMemoryScene}`);
    }
    Trace.end(`${TAG}_triGc`);
    let funcCostTime: number = Date.now() - startTime;
    log.showInfo(TAG, `forceFullGC -> end forceFullGC, costTime:${funcCostTime}, isMemoryScene:${isMemoryScene}`);
  }

  /**
   * 延迟上报首次回收请求，随后定期上报并尝试触发全量 GC。
   *
   * @param isFullGcScene 为 true 时无需检查静态内存场景即可安排回收。
   */
  private reportDelayReclaimIfNeed(isFullGcScene: boolean): void {
    if (!isFullGcScene && !MemoryManager.getInstance().checkIsStaticMemoryScene()) {
      log.showInfo(TAG, `not in static memory scene, return`);
      return;
    }
    setTimeout(() => {
      AnimateToScheduleUtils.reportReclaimMem();
      this.closeTimerInfo.length = 0;
      this.closeTimerInfo.push(new Date().toString());

      let needClearInEnd = MemoryManager.getInstance().isDeviceSupported();
      this.intervalId = setInterval(() => {
        if (needClearInEnd && !AppStorage.get(IS_IN_END)) {
          clearInterval(this.intervalId);
          log.showWarn(TAG, `clearInterval -> reportReclaimMem ${this.intervalId}, reason: isInEnd changed!`);
          this.intervalId = 0;
          return;
        }
        log.showInfo(TAG, `setInterval -> reportReclaimMem ${this.intervalId}`);
        AnimateToScheduleUtils.reportReclaimMem();
        try {
          ArkTools.forceFullGC();
        } catch (error) {
          log.error(TAG, `forceFullGC failed: ${error}`);
        }
        this.closeTimerInfo.push(new Date().toString());
      }, STATIC_SCENE_RECLAIM_INTERVAL);
    }, 3000);
  }

  /**
   * 停止当前周期回收定时器，通知横幅触发的请求除外。
   *
   * @param info 停止定时器时记录的操作或视图标识。
   */
  public clearInterval(info: string): void {
    // if (MemoryUtils.isMemoryScene() && MemoryManager.getInstance().checkIsStaticMemoryScene()) {
    //   log.showInfo(TAG, 'cancel clear interval in memory static testing scene');
    //   return;
    // }
    if (this.intervalId) {
      if (info === 'NOTIFICATION_BANNER') {
        return;
      }
      log.showInfo(TAG, `closeInterval -> close by action : ${info}`);
      let date = new Date().toString();
      this.closeTimerInfo.push(`${date} ||| ${info}`);
      clearInterval(this.intervalId);
      this.intervalId = 0;
    }
  }
}
