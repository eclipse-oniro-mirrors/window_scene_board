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
import { TrimLevel, ViewType } from '@ohos/frameworkwrapper';
import { TrimScene } from './MemoryManager';
import { LogDomain, LogHelper } from '@ohos/basicutils';
import type { GcDecider } from './GcDecider';
import { ClearMissionFullGcDecider, PssGcDecider } from './GcDecider';

const TAG = 'StrategyFactory';
const log: LogHelper = LogHelper.getLogHelper(LogDomain.SCB, TAG);

/**
 * 指定某个场景下单个视图的默认回收等级。
 *
 * @since 2023-11-04
 */
export class TrimStrategy {
  viewType: ViewType | string;
  scene: TrimScene;
  level: TrimLevel;

  /**
   * 将视图与指定场景下的回收等级关联。
   *
   * @param viewType 内置视图类型或自定义控制器标识。
   * @param scene 触发策略的场景。
   * @param level 系统未指定覆盖等级时采用的默认值。
   */
  constructor(viewType: ViewType | string, scene: TrimScene, level: TrimLevel) {
    this.viewType = viewType;
    this.scene = scene;
    this.level = level;
  }
}

/**
 * 将回收场景与评估内存样本的 GC 策略关联。
 *
 * @since 2023-11-04
 */
export class GcMonitorStrategy {
  scene: TrimScene;

  /**
   * 分发视图回收回调后评估内存样本的决策器。
   */
  gcDecider: GcDecider;

  /**
   * 为回收场景指定 GC 决策器。
   *
   * @param scene 触发内存采样的场景。
   * @param decider 判断是否需要请求 GC 的策略。
   */
  constructor(scene: TrimScene, decider: GcDecider) {
    this.scene = scene;
    this.gcDecider = decider;
  }
}

/**
 * 根据产品提供的策略列表构建内存管理器使用的查询表。
 *
 * @since 2023-11-04
 */
export abstract class StrategyFactory {
  public constructor() {
  }

  /**
   * 合并视图回收策略。同一场景和视图出现多次时，以最后一项为准。
   *
   * @param map 按场景和视图类型依次索引的目标策略表。
   */
  public intTrimStrategyMap(map: Map<TrimScene, Map<ViewType | string, TrimLevel>>): void {
    let array: Array<TrimStrategy> = this.buildTrimStrategies();
    log.showInfo(`intTrimStrategyMap -> get trimStrategy, length:${array.length}`);
    for (const strategy of array) {
      let levelMap: Map<ViewType | string, TrimLevel> | undefined = map.get(strategy.scene);
      if (!levelMap) {
        levelMap = new Map<ViewType | string, TrimLevel>();
        map.set(strategy.scene, levelMap);
      }
      levelMap.set(strategy.viewType, strategy.level);
    }
  }

  /**
   * 合并 GC 策略。同一场景出现多次时，以最后一项为准。
   *
   * @param map 按回收场景索引的目标决策器表。
   */
  public intGcStrategyMap(map: Map<TrimScene, GcDecider>): void {
    let array: Array<GcMonitorStrategy> = this.buildGcMonitorStrategies();
    log.showInfo(`intGcStrategyMap -> get gcStrategy, length:${array.length}`);
    for (const strategy of array) {
      map.set(strategy.scene, strategy.gcDecider);
    }
  }

  /**
   * 由子类提供当前产品的视图回收策略。
   *
   * @returns 按应用顺序排列的策略列表，可包含覆盖项。
   */
  protected abstract buildTrimStrategies(): Array<TrimStrategy>;

  /**
   * 由子类提供当前产品的 GC 监控策略。
   *
   * @returns 按应用顺序排列的策略列表，可包含同一场景的覆盖项。
   */
  protected abstract buildGcMonitorStrategies(): Array<GcMonitorStrategy>;
}

/**
 * 提供手机产品的视图回收等级和 GC 监控策略。
 *
 * @since 2023-11-04
 */
export class PhoneStrategyFactory extends StrategyFactory {
  protected buildTrimStrategies(): Array<TrimStrategy> {
    let array: Array<TrimStrategy> = new Array<TrimStrategy>();
    array.push(new TrimStrategy(ViewType.DESKTOP, TrimScene.CLEAR_MISSION, TrimLevel.LIGHT));
    array.push(new TrimStrategy(ViewType.DESKTOP, TrimScene.CLEAR_MISSION_FULL, TrimLevel.COMPLETE));
    array.push(new TrimStrategy(ViewType.DESKTOP, TrimScene.CLEAR_MISSION_FULL, TrimLevel.CRITICAL));
    array.push(new TrimStrategy(ViewType.DESKTOP, TrimScene.LOCK_SCREEN, TrimLevel.LIGHT));
    array.push(new TrimStrategy(ViewType.DESKTOP, TrimScene.OPEN_APP, TrimLevel.LIGHT));

    array.push(new TrimStrategy(ViewType.CONTROL_CENTER, TrimScene.CLEAR_MISSION, TrimLevel.LIGHT));
    array.push(new TrimStrategy(ViewType.CONTROL_CENTER, TrimScene.LOCK_SCREEN, TrimLevel.COMPLETE));

    array.push(new TrimStrategy(ViewType.DROPDOWN, TrimScene.CLEAR_MISSION, TrimLevel.LIGHT));
    array.push(new TrimStrategy(ViewType.DROPDOWN, TrimScene.LOCK_SCREEN, TrimLevel.COMPLETE));
    array.push(new TrimStrategy(ViewType.DROPDOWN, TrimScene.CLEAR_MISSION_FULL, TrimLevel.CRITICAL));
    array.push(new TrimStrategy(ViewType.DROPDOWN, TrimScene.MEMORY_LEVEL, TrimLevel.COMPLETE));

    array.push(new TrimStrategy(ViewType.GLOBAL_SEARCH, TrimScene.CLEAR_MISSION, TrimLevel.LIGHT));
    array.push(new TrimStrategy(ViewType.GLOBAL_SEARCH, TrimScene.LOCK_SCREEN, TrimLevel.COMPLETE));

    array.push(new TrimStrategy(ViewType.WALLPAPER, TrimScene.CLEAR_MISSION, TrimLevel.LIGHT));
    array.push(new TrimStrategy(ViewType.WALLPAPER, TrimScene.LOCK_SCREEN, TrimLevel.COMPLETE));
    array.push(new TrimStrategy(ViewType.WALLPAPER, TrimScene.MEMORY_LEVEL, TrimLevel.COMPLETE));

    array.push(new TrimStrategy(ViewType.NEGATIVE_SCREEN, TrimScene.CLEAR_MISSION_FULL, TrimLevel.CRITICAL));

    array.push(new TrimStrategy(ViewType.VOLUME, TrimScene.CLEAR_MISSION_FULL, TrimLevel.CRITICAL));

    array.push(new TrimStrategy(ViewType.GLOBAL_SEARCH, TrimScene.CLEAR_MISSION_FULL, TrimLevel.CRITICAL));

    array.push(new TrimStrategy(ViewType.RECENT, TrimScene.CLEAR_MISSION_FULL, TrimLevel.CRITICAL));
    return array;
  }

  protected buildGcMonitorStrategies(): Array<GcMonitorStrategy> {
    // let defaultPssThreshold: bigint = MemoryUtils.getDefaultPssThreshold();
    let array: Array<GcMonitorStrategy> = new Array<GcMonitorStrategy>();
    // array.push(new GcMonitorStrategy(TrimScene.CLEAR_MISSION, new PssGcDecider(defaultPssThreshold)));
    array.push(new GcMonitorStrategy(TrimScene.CLEAR_MISSION, new PssGcDecider()));
    // array.push(new GcMonitorStrategy(TrimScene.MEMORY_LEVEL, new PssGcDecider(defaultPssThreshold)));
    array.push(new GcMonitorStrategy(TrimScene.MEMORY_LEVEL, new PssGcDecider()));

    // array.push(new GcMonitorStrategy(TrimScene.CLEAR_MISSION_FULL, new ClearMissionFullGcDecider(defaultPssThreshold)));
    array.push(new GcMonitorStrategy(TrimScene.CLEAR_MISSION_FULL, new ClearMissionFullGcDecider()));
    // array.push(new GcMonitorStrategy(TrimScene.MEMORY_LEVEL, new ClearMissionFullGcDecider(defaultPssThreshold)));
    array.push(new GcMonitorStrategy(TrimScene.MEMORY_LEVEL, new ClearMissionFullGcDecider()));
    return array;
  }
}