/*
 * Copyright (c) 2026 Hunan OpenValley Digital Industry Development Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *  http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

/** 单条贴边边栏快照（系统触控层用） */
export class FloatEdgeBarTouchState {
  containerId: number = 0;
  dockSide: number = 0;
  posY: number = 0;

  constructor(containerId: number, dockSide: number, posY: number) {
    this.containerId = containerId;
    this.dockSide = dockSide;
    this.posY = posY;
  }
}

/** 按屏维护的边栏列表，commit 递增触发 overlay 刷新 */
@Observed
export class FloatEdgeBarScreenState {
  @Track bars: FloatEdgeBarTouchState[] = [];
  @Track commit: number = 0;
}
