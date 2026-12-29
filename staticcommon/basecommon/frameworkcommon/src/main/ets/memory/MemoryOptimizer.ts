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
import { LogDomain, Logger } from '@ohos/basicutils';

const TAG = 'MemoryOptimizer';
const log: Logger = Logger.getLogHelper(LogDomain.SCB);

/**
 * 按键保存监听器的弱引用，避免因注册而延长监听器的生命周期。
 */
class MemoryOptimizer<K, T extends Object> {
  private map: Map<K, WeakRef<T>> = new Map();

  /**
   * 替换指定键的弱引用。调用方需在监听期间持有监听器的强引用。
   *
   * @param key 查找和注销监听器时使用的键。
   * @param listener 通过弱引用保存的监听器。
   */
  public register(key: K, listener: T): void {
    this.map.set(key, new WeakRef(listener));
  }

  /**
   * 移除注册项，即使对应监听器已被回收也可移除。
   *
   * @param key 注册时使用的键。
   * @returns 删除前存在对应键时返回 true。
   */
  public unregister(key: K): boolean {
    return this.map.delete(key);
  }

  /**
   * 按键获取弱引用指向的监听器。
   *
   * @param key 注册时使用的键。
   * @returns 对应监听器，键不存在或对象已被回收时返回 undefined。
   */
  public get(key: K): T | undefined {
    const ref = this.map.get(key);
    return ref && ref.deref();
  }

  /**
   * 按映射表的迭代顺序收集存活的监听器，保留表中已失效的条目。
   *
   * @returns 持有监听器强引用的数组快照。
   */
  public getAll(): T[] {
    let result: T[] = [];
    let temp: (T | undefined)[] = Array
      .from(this.map.values())
      .map(item => item.deref());
    if (temp) {
      for (let idx = 0; idx < temp.length; idx++) {
        if (temp[idx] !== undefined) {
          result.push(temp[idx] as T);
        }
      }
    }
    return result;
  }

  /**
   * 清空所有注册项，不触发监听器回调。
   */
  public release(): void {
    this.map.clear();
  }
}

/**
 * 网格布局进入优化状态及恢复时使用的回调。
 */
export class GridlayoutMemoryListener {
  /**
   * 进入优化状态后调用，默认不执行操作。
   */
  onOptimize: () => void = () => {
  };
  /**
   * 结束或取消优化后调用，默认不执行操作。
   */
  onRecover: () => void = () => {
  };
}

/**
 * 协调已注册的网格布局监听器执行优化与恢复。
 */
export class GridLayoutMemoryOptimizer extends MemoryOptimizer<string, GridlayoutMemoryListener> {
  /**
   * 供观察者读取的当前优化状态。
   */
  private active: MemoryStateEx<boolean> = new MemoryStateEx(false);
  /**
   * 是否允许启动新一轮优化。
   */
  private enable: boolean = true;

  /**
   * 先标记优化已启动，再通知监听器。优化被禁用或已启动时直接返回。
   */
  public start(): void {
    if (!this.enable) {
      log.showWarn(TAG, 'optimizer is disabled, cannot start');
      return;
    }
    if (this.active.value) {
      log.showWarn(TAG, 'optimizer is already started');
      return;
    }
    log.showWarn(TAG, 'start optimize');
    this.active.value = true;
    this.optimize();
  }

  /**
   * 清除活动标记并通知恢复，同一轮优化只触发一次恢复。
   */
  public end(): void {
    if (!this.active.value) {
      return;
    }
    log.showWarn(TAG, 'end optimize');
    this.active.value = false;
    this.recover();
  }

  /**
   * 取消正在进行的优化，通知恢复前记录中断原因。
   *
   * @param msg 取消优化的原因。
   */
  public cancel(msg: string): void {
    if (!this.active.value) {
      return;
    }
    log.showWarn(TAG, `cancel optimize by ${msg}`);
    this.active.value = false;
    this.recover();
  }

  private optimize(): void {
    this.getAll().forEach(item => {
      item.onOptimize();
    });
  }

  private recover(): void {
    this.getAll().forEach(item => {
      item.onRecover();
    });
  }

  /**
   * 控制后续启动请求，不中断正在进行的优化。
   *
   * @param enable 是否允许启动新一轮优化。
   */
  public setEnable(enable: boolean): void {
    this.enable = enable;
  }

  /**
   * 读取优化是否正在进行的可观察状态，该状态独立于启动开关。
   *
   * @returns 各调用方共享的当前优化状态对象。
   */
  public getEnableState(): MemoryStateEx<boolean> {
    return this.active;
  }
}

@Observed
export class MemoryStateEx<T> {
  private _value: T;

  /**
   * 初始化可观察值。
   *
   * @param defaultVal 首次赋值前读取到的值。
   * @param logMsg 当前实现未使用此参数。
   */
  constructor(defaultVal: T, logMsg: string = '') {
    this._value = defaultVal;
  }

  get value(): T {
    return this._value;
  }

  set value(val: T) {
    if (this._value !== val) {
      this._value = val;
    }
  }
}