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

const TAG = 'MemoryInfo';

/**
 * 采样任务和 GC 决策器共用的进程内存数据。
 *
 * @since 2023-11-04
 */
export class MemoryInfo {
  /**
   * 进程的比例集大小（PSS），单位为 KB。
   */
  public pss: bigint = BigInt(0);

  /**
   * 进程的原生堆内存占用量，单位为 KB。
   */
  public nativeHeap: bigint = BigInt(0);

  /**
   * 将内存样本格式化为诊断日志。
   *
   * @param info 监控任务返回的内存样本。
   * @returns 包含两项内存数值及其单位的描述。
   */
  public static toString(info: MemoryInfo): String {
    return `memory:[pss:${info?.pss?.toString()}KB,native:${info?.nativeHeap?.toString()}KB]`;
  }
}
