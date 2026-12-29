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
import { LogDomain, LogHelper } from '@ohos/basicutils';
import { GcController } from './GcController';
import { MemoryInfo } from './MemoryInfo';
import type { GcDecider } from './GcDecider';
import { DEFAULT_PSS_DECIDER } from './GcDecider';
import { taskpool } from '@kit.ArkTS';

const TAG: string = 'MemoryMonitor';
const log: LogHelper = LogHelper.getLogHelper(LogDomain.SCB, TAG);

/**
 * 根据 GC 策略评估定时采集和按需采集的内存样本。
 */
export class MemoryMonitor {
  private static mInstance: MemoryMonitor;

  private taskId: number | null = null;

  private mMonitorInterval: number = 0;

  private mDefaultGcDecider: GcDecider | undefined = undefined;

  private constructor() {
  }

  /**
   * 首次访问时创建内存监控器。
   *
   * @returns 管理周期采样定时器的共享实例。
   */
  public static getInstance(): MemoryMonitor {
    if (MemoryMonitor.mInstance == null) {
      MemoryMonitor.mInstance = new MemoryMonitor();
    }
    return MemoryMonitor.mInstance;
  }

  /**
   * 选用默认 PSS 策略并替换已有的采样定时器。
   *
   * @returns 在定时器设置完成后兑现的 Promise。
   */
  public async startMonitor(): Promise<void> {
    // this.mMonitorInterval = MemoryUtils.getMemoryMonitorInterval();
    this.mDefaultGcDecider = DEFAULT_PSS_DECIDER;
    // log.showInfo(`startMonitor -> mMonitorInterval:${this.mMonitorInterval}`);
    this.resetMonitorInterval();
  }

  /**
   * 发起一次采样并重置周期定时器，不等待采样结果。
   *
   * @param reason 触发 GC 时转交给控制器的请求原因。
   * @param decider 仅用于本次采样的可选决策器。
   * @returns 在重新设置定时器后兑现的 Promise。
   */
  public async trimMonitorOnce(reason: string, decider?: GcDecider): Promise<void> {
    this.doMonitor(reason, decider);
    this.resetMonitorInterval();
  }

  /**
   * 在线程池中执行内存采样任务。
   *
   * @returns 兑现为内存样本的 Promise，任务失败时结果为 undefined。
   */
  public async getMemoryInfo(): Promise<MemoryInfo | undefined> {
    try {
      const task = new taskpool.Task(getMemoryInfo);
      return await taskpool.execute(task) as MemoryInfo;
    } catch (error) {
      log.error(`getMemoryInfo error ${error.code}`);
    }
    return undefined;
  }

  /**
   * 替换周期定时器，从本次调用开始重新计算采样间隔。
   */
  private resetMonitorInterval(): void {
    if (this.taskId != null) {
      clearInterval(this.taskId);
    }
    this.taskId = setInterval(() => {
      this.doMonitor('monitor by interval task');
    }, this.mMonitorInterval);
  }

  /**
   * 仅在获取到内存样本且决策器判定需要回收时请求 GC。
   *
   * @param reason 本次采样和后续 GC 请求的原因。
   * @param decider 本次采样的决策器，未提供时使用默认决策器。
   */
  private async doMonitor(reason: string, decider?: GcDecider): Promise<void> {
    let info: MemoryInfo | undefined = await this.getMemoryInfo();
    if (decider === undefined || decider === null) {
      decider = this.mDefaultGcDecider;
    }
    log.showInfo(`doMonitor -> reason:${reason}, memoryInfo:${MemoryInfo.toString(info)}, gcDecider:${decider?.toString()}`);
    if (info && decider?.isNeedRequestGc(info)) {
      GcController.getInstance().requestGcTask(reason);
    }
  }
}

/**
 * 在工作线程中创建内存样本，当前各计数器保留初始值。
 *
 * @returns 兑现为新建内存样本的 Promise。
 */
async function getMemoryInfo(): Promise<MemoryInfo> {
  'use concurrent';
  let memoryInfo: MemoryInfo = new MemoryInfo();
  // memoryInfo.pss = MemoryUtils.getPss();
  // memoryInfo.nativeHeap = MemoryUtils.getNativeHeapSize();
  return memoryInfo;
}