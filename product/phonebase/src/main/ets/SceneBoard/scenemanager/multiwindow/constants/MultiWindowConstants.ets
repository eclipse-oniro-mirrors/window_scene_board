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

export class MultiWindowConstants {
  static readonly ONE_STEP_BG_SHOW_RATIO: number = 0.08;
  /** 应用内上滑：超过该屏高比例后才显示「松手开小窗」图标，避免短滑回桌面误显 */
  static readonly ONE_STEP_FLOAT_ICON_SHOW_RATIO: number = 0.15;
  static readonly ONE_STEP_BG_MAX_OPACITY: number = 0.35;
  static readonly ONE_STEP_FLOAT_HOT_WIDTH_RATIO: number = 0.18;
  static readonly ONE_STEP_FLOAT_HOT_HEIGHT_RATIO: number = 0.18;
  static readonly MINI_FLOAT_PREVIEW_BG_COLOR: string = 'rgba(255, 255, 255, 0.45)';
  static readonly MINI_FLOAT_PREVIEW_BORDER_COLOR: string = 'rgba(255, 255, 255, 0.85)';
  /** 一步分屏命中热区时的示意区域比例：横屏左半屏，竖屏上半屏 */
  static readonly ONE_STEP_SPLIT_PREVIEW_WIDTH_RATIO: number = 0.5;
  static readonly ONE_STEP_SPLIT_PREVIEW_HEIGHT_RATIO: number = 0.45;
  static readonly ONE_STEP_SPLIT_PREVIEW_BG_COLOR: string = 'rgba(255, 255, 255, 0.28)';
  static readonly ONE_STEP_SPLIT_PREVIEW_BORDER_COLOR: string = 'rgba(255, 255, 255, 0.85)';
  static readonly ONE_STEP_SPLIT_PREVIEW_BORDER_RADIUS: number = 24;
  /** 一步分屏示意区域展开/收缩动画时长 */
  static readonly ONE_STEP_SPLIT_PREVIEW_ANIM_DURATION: number = 500;
  static readonly ONE_STEP_SPLIT_CENTER_X_RATIO: number = 0.22;
  static readonly ONE_STEP_SPLIT_CENTER_Y_RATIO: number = 0.22;
  static readonly ONE_STEP_SPLIT_RADIUS_X_RATIO: number = 0.18;
  static readonly ONE_STEP_SPLIT_RADIUS_Y_RATIO: number = 0.12;
  static readonly ONE_STEP_ICON_SIZE: number = 48;
  // 小窗宽度 = 全屏宽度 * 该比例（悬浮窗 DEFAULT_WIDTH_RATIO 为 0.79）
  static readonly MINI_FLOAT_WIDTH_RATIO: number = 0.28;
  /** 小窗/预览/提示图标距屏幕右边缘 */
  static readonly MINI_FLOAT_RIGHT_MARGIN_VP: number = 26;
  /** 小窗/预览/提示图标距状态栏下边缘 */
  static readonly MINI_FLOAT_TOP_MARGIN_VP: number = 26;
  /** 一步小窗落位动画时长（与遮罩/桌面渐显同步） */
  static readonly MINI_FLOAT_ANIM_DURATION: number = 400;
  /** 小窗/悬浮窗与多任务卡片之间的共享元素过渡时长 */
  static readonly FLOAT_RECENT_TRANSITION_DURATION: number = 320;
  /** 拖至状态栏全屏落位：全屏背景模糊半径 */
  static readonly FLOAT_DROP_TO_FULL_BLUR_RADIUS: number = 30;
  /** 拖至状态栏全屏落位：落位框四边内缩（vp） */
  static readonly FLOAT_DROP_TO_FULL_INSET_VP: number = 32;
  /** 拖至状态栏全屏落位：内缩区域白色半透明遮罩 */
  static readonly FLOAT_DROP_TO_FULL_MASK_COLOR: string = 'rgba(255, 255, 255, 0.45)';
  /** 拖至状态栏全屏落位：落位框边框色 */
  static readonly FLOAT_DROP_TO_FULL_BORDER_COLOR: string = 'rgba(255, 255, 255, 0.85)';
  /** 拖至状态栏全屏落位：落位框圆角 */
  static readonly FLOAT_DROP_TO_FULL_BORDER_RADIUS: number = 16;
  /** 贴边缩入边栏：条宽度（vp，与 SCBSideEdgeBarOptions 对齐） */
  static readonly FLOAT_EDGE_BAR_WIDTH_VP: number = 24;
  /** 贴边缩入边栏：条高度（vp） */
  static readonly FLOAT_EDGE_BAR_HEIGHT_VP: number = 104;
  /** 贴边缩入边栏：默认 Y（vp，无有效拖动 Y 时） */
  static readonly FLOAT_EDGE_BAR_DEFAULT_Y_VP: number = 96;
  /** 贴边缩入边栏：屏外占比阈值（≥ 2/5 则缩入） */
  static readonly FLOAT_EDGE_DOCK_OFFSCREEN_RATIO: number = 0.4;
  /** 贴边缩入动画时长 */
  static readonly FLOAT_EDGE_DOCK_ANIM_DURATION: number = 250;
  /** 边栏点击恢复：从边栏展开 */
  static readonly FLOAT_EDGE_RESTORE_EXPAND_DURATION: number = 180;
  /** 边栏点击恢复：横移到默认 X */
  static readonly FLOAT_EDGE_RESTORE_SLIDE_DURATION: number = 140;
  /** 边栏点击热区向内扩展（vp，便于贴左缘时点击） */
  static readonly FLOAT_EDGE_BAR_TOUCH_EXPAND_VP: number = 12;
  /** 边栏垂直 Pan 触发距离（vp，与 Tap 互斥） */
  static readonly FLOAT_EDGE_BAR_PAN_DISTANCE_VP: number = 8;
  /** 默认小窗落位判定容差（vp） */
  static readonly FLOAT_MINI_DEFAULT_POS_TOLERANCE_VP: number = 2;
  /** 贴边边栏背景色 */
  static readonly FLOAT_EDGE_BAR_BG_COLOR: string = 'rgba(255, 255, 255, 0.45)';
  /** 贴边边栏边框色 */
  static readonly FLOAT_EDGE_BAR_BORDER_COLOR: string = 'rgba(255, 255, 255, 0.85)';
  /** 贴边边栏圆角 */
  static readonly FLOAT_EDGE_BAR_BORDER_RADIUS: number = 16;
  /** 贴边边栏视觉倾斜角（deg，已弃用，保持 0 避免热区错位） */
  static readonly FLOAT_EDGE_BAR_ROTATE_DEG: number = 0;
  /** 贴边边栏渐变起始色 */
  static readonly FLOAT_EDGE_BAR_GRADIENT_START: string = 'rgba(255, 255, 255, 0.52)';
  /** 贴边边栏渐变结束色 */
  static readonly FLOAT_EDGE_BAR_GRADIENT_END: string = 'rgba(255, 255, 255, 0.38)';
  /** 悬浮窗标题栏：全屏/关闭/拖动可点区域高度（vp） */
  static readonly FLOAT_TITLE_BAR_TOUCH_HEIGHT_VP: number = 44;
  /** 悬浮窗标题栏：中间三点拖动可点宽度（vp） */
  static readonly FLOAT_TITLE_DRAG_TOUCH_WIDTH_VP: number = 112;
  /** 悬浮窗标题栏：全屏/关闭单侧可点区域边长（vp） */
  static readonly FLOAT_TITLE_SIDE_BTN_TOUCH_SIZE_VP: number = 48;
  /** AppStorage：驱动系统层左缘触控 overlay 刷新 */
  static readonly FLOAT_EDGE_BAR_REFRESH_KEY: string = 'floatEdgeBarRefreshTick';
}

export class HotRect {
  left: number = 0;
  top: number = 0;
  right: number = 0;
  bottom: number = 0;

  constructor(left: number = 0, top: number = 0, right: number = 0, bottom: number = 0) {
    this.left = left;
    this.top = top;
    this.right = right;
    this.bottom = bottom;
  }
}

export class OneStepPoint {
  x: number = 0;
  y: number = 0;

  constructor(x: number = 0, y: number = 0) {
    this.x = x;
    this.y = y;
  }
}
