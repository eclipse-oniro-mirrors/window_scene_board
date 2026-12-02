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

import { SCBScreenProperty } from '@ohos/windowscene';
import { FloatEdgeDockSide } from './SCBFloatManager';
import { MultiWindowConstants } from './constants/MultiWindowConstants';

/** 系统层（屏幕坐标）边栏几何，Panel 与系统层共用 */
export class FloatEdgeBarLayoutUtil {
  static isLeftDock(dockSide: number): boolean {
    return dockSide === FloatEdgeDockSide.LEFT;
  }

  /** 左右均缩进一半宽度，呈现半个胶囊效果 */
  static getBarPosX(dockSide: number, screenProperty: SCBScreenProperty): number {
    const barW = MultiWindowConstants.FLOAT_EDGE_BAR_WIDTH_VP;
    const touchExpand = MultiWindowConstants.FLOAT_EDGE_BAR_TOUCH_EXPAND_VP;
    const screenWVp = px2vp(screenProperty.width);
    if (FloatEdgeBarLayoutUtil.isLeftDock(dockSide)) {
      return -barW / 2;
    }
    return screenWVp - barW - touchExpand + barW / 2;
  }

  static getTouchStackWidth(): number {
    return MultiWindowConstants.FLOAT_EDGE_BAR_WIDTH_VP + MultiWindowConstants.FLOAT_EDGE_BAR_TOUCH_EXPAND_VP;
  }

  static getTouchPaddingLeft(dockSide: number): number {
    return FloatEdgeBarLayoutUtil.isLeftDock(dockSide) ? 0 :
      MultiWindowConstants.FLOAT_EDGE_BAR_TOUCH_EXPAND_VP;
  }

  static getTouchPaddingRight(dockSide: number): number {
    return FloatEdgeBarLayoutUtil.isLeftDock(dockSide) ?
      MultiWindowConstants.FLOAT_EDGE_BAR_TOUCH_EXPAND_VP : 0;
  }

  /** 边栏 Y 限制在状态栏下缘与屏底之间 */
  static clampBarPosY(posY: number, screenProperty: SCBScreenProperty, statusBarHeightVp: number): number {
    const barH = MultiWindowConstants.FLOAT_EDGE_BAR_HEIGHT_VP;
    const screenHVp = px2vp(screenProperty.height);
    const minY = statusBarHeightVp;
    const maxY = Math.max(minY, screenHVp - barH);
    return Math.min(Math.max(posY, minY), maxY);
  }
}
