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

import image from '@ohos.multimedia.image';
import { appManager } from '@kit.AbilityKit';
import { LogDomain, Logger } from '@ohos/basicutils';

const TAG = 'DockIconOverrideManager';
const log: Logger = Logger.getLogHelper(LogDomain.HOME);

// 图标覆盖/进度数据变化时的监听回调，AppItem 注册后可在数据变化时同步刷新自身状态
export type DockIconOverrideListener = (bundleName: string) => void;

// 与 kit 侧 quickBarManager.ProgressState 保持一致
export enum DockProgressState {
  NO_PROGRESS = 0,
  NORMAL = 1,
  PAUSED = 2,
  ERROR = 3
}

export class DockIconOverrideInfo {
  bundleName: string = '';
  combineIcon?: image.PixelMap;
  foregroundIcon?: image.PixelMap;
  backgroundIcon?: image.PixelMap;
  progressState: number = DockProgressState.NO_PROGRESS;
  completed: number = 0;
  total: number = 100;
}

/**
 * 快捷栏应用图标覆盖信息（融合图标/分层图标/进度）的内存管理，按 bundleName 索引。
 * 当前版本只做内存态，进程重启后由应用重新下发。
 */
export class DockIconOverrideManager {
  private static instance: DockIconOverrideManager | undefined = undefined;
  private overrides: Map<string, DockIconOverrideInfo> = new Map<string, DockIconOverrideInfo>();
  private listeners: Set<DockIconOverrideListener> = new Set<DockIconOverrideListener>();
  private version: number = 0;

  public static getInstance(): DockIconOverrideManager {
    if (!DockIconOverrideManager.instance) {
      DockIconOverrideManager.instance = new DockIconOverrideManager();
    }
    return DockIconOverrideManager.instance;
  }

  private constructor() {
    this.registerAppProcessObserver();
  }

  /**
   * 监听应用进程退出：进度属于应用运行期的数据，进程被 kill 后不应在快捷栏残留进度条。
   */
  private registerAppProcessObserver(): void {
    const observer: appManager.ApplicationStateObserver = {
      onForegroundApplicationChanged: (appStateData: appManager.AppStateData): void => {},
      onAbilityStateChanged: (abilityStateData: appManager.AbilityStateData): void => {},
      onProcessCreated: (processData: appManager.ProcessData): void => {},
      onProcessDied: (processData: appManager.ProcessData): void => {
        this.clearProgress(processData?.bundleName);
      },
      onProcessStateChanged: (processData: appManager.ProcessData): void => {},
      onAppStarted: (appStateData: appManager.AppStateData): void => {},
      onAppStopped: (appStateData: appManager.AppStateData): void => {}
    };
    try {
      appManager.on('applicationState', observer);
      log.showInfo(TAG, 'register applicationState observer to clear progress on process died');
    } catch (err) {
      log.showError(TAG, `register applicationState observer failed, code: ${err?.code}, msg: ${err?.message}`);
    }
  }

  /**
   * 清理指定应用的进度（已下发的融合/分层图标保持不变）。
   */
  public clearProgress(bundleName: string): void {
    const info: DockIconOverrideInfo | undefined = this.overrides.get(bundleName);
    if (!info || info.progressState === DockProgressState.NO_PROGRESS) {
      return;
    }
    info.progressState = DockProgressState.NO_PROGRESS;
    info.completed = 0;
    this.notifyChanged(bundleName, 'app process died, clear progress');
  }

  public getOverride(bundleName: string): DockIconOverrideInfo | undefined {
    if (!bundleName) {
      return undefined;
    }
    return this.overrides.get(bundleName);
  }

  /**
   * 注册数据变化监听，AppItem 注册后可在进度/图标变化时同步刷新
   */
  public registerListener(listener: DockIconOverrideListener): void {
    this.listeners.add(listener);
  }

  public unregisterListener(listener: DockIconOverrideListener): void {
    this.listeners.delete(listener);
  }

  public setCombineIcon(bundleName: string, combineIcon: image.PixelMap): void {
    const info: DockIconOverrideInfo = this.getOrCreate(bundleName);
    info.combineIcon = combineIcon;
    info.foregroundIcon = undefined;
    info.backgroundIcon = undefined;
    this.notifyChanged(bundleName, 'combine icon');
  }

  public setLayeredIcon(bundleName: string, foregroundIcon: image.PixelMap,
    backgroundIcon: image.PixelMap): void {
    const info: DockIconOverrideInfo = this.getOrCreate(bundleName);
    info.combineIcon = undefined;
    info.foregroundIcon = foregroundIcon;
    info.backgroundIcon = backgroundIcon;
    this.notifyChanged(bundleName, 'layered icon');
  }

  public setProgressState(bundleName: string, state: number): void {
    const info: DockIconOverrideInfo = this.getOrCreate(bundleName);
    info.progressState = state;
    if (state === DockProgressState.NO_PROGRESS) {
      info.completed = 0;
    }
    this.notifyChanged(bundleName, `progress state: ${state}`);
  }

  public setProgressValue(bundleName: string, completed: number, total: number): void {
    const info: DockIconOverrideInfo = this.getOrCreate(bundleName);
    info.completed = completed;
    info.total = total;
    // 进度条默认关闭：这里只更新进度值，是否显示由 setProgressState 决定，
    // 避免应用只调用 setProgressValue 时快捷栏图标上就默认出现进度条。
    this.notifyChanged(bundleName, `progress value: ${completed}/${total}`);
  }

  private getOrCreate(bundleName: string): DockIconOverrideInfo {
    let info: DockIconOverrideInfo | undefined = this.overrides.get(bundleName);
    if (!info) {
      info = new DockIconOverrideInfo();
      info.bundleName = bundleName;
      this.overrides.set(bundleName, info);
    }
    return info;
  }

  private notifyChanged(bundleName: string, reason: string): void {
    this.version++;
    log.showInfo(TAG, `${reason}, bundleName: ${bundleName}, version: ${this.version}`);
    this.listeners.forEach((listener: DockIconOverrideListener) => {
      listener(bundleName);
    });
  }
}
