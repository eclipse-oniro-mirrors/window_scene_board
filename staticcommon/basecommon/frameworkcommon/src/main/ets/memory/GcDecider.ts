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
import type { MemoryInfo } from './MemoryInfo';

/**
 * 内存监控器在请求 GC 前使用的判断策略。
 *
 * @since 2023-11-04
 */
export interface GcDecider {
  /**
   * 根据单次采样判断是否需要请求 GC。
   *
   * @param info 进程内存样本。
   * @returns 需要监控器请求 GC 时返回 true。
   */
  isNeedRequestGc(info: MemoryInfo): boolean;

  /**
   * 生成用于内存监控日志的策略描述。
   *
   * @returns 可写入日志的策略信息。
   */
  toString(): string;
}

/**
 * 当样本的 PSS 非零且严格大于阈值时请求 GC。
 */
export class PssGcDecider implements GcDecider {
  monitorPss: bigint;

  /**
   * 创建 PSS 决策器，当前构造函数未初始化阈值字段。
   *
   * @param monitorPss 可选的 PSS 阈值，当前未使用。
   */
  constructor(monitorPss?: bigint) {
    // this.monitorPss = monitorPss ?? DEFAULT_MEMORY_GC_PSS_KB;
  }

  public isNeedRequestGc(info: MemoryInfo): boolean {
    if (!info || !info.pss) {
      return false;
    }
    return info.pss > this.monitorPss;
  }

  public toString(): string {
    return this.monitorPss.toString();
  }
}

/**
 * 在全量任务清理场景中沿用 PSS 阈值判断策略。
 */
export class ClearMissionFullGcDecider extends PssGcDecider {
  public isNeedRequestGc(info: MemoryInfo): boolean {
    // if (MemoryUtils.isMemoryScene()) {
    //   return true;
    // }
    return super.isNeedRequestGc(info);
  }
}

// export const DEFAULT_PSS_DECIDER: PssGcDecider = new PssGcDecider(MemoryUtils.getDefaultPssThreshold());
export const DEFAULT_PSS_DECIDER: PssGcDecider = new PssGcDecider();
