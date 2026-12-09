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
import { StartAndExitUtil, StartAndExitResponse } from "@ohos/launchercommon";
import {
  FloatingSceneCommonStyle,
  FloatingScenePortraitStyle,
  ScbNumber,
  SCBKeyboardManager,
  SCBSceneContainerSession,
  SCBSceneContainerState,
  SCBScenePanelManager,
  SCBSceneSession,
  SCBSceneSessionManager,
  SCBScreenProperty,
  SCBSystemSceneSession,
  windowMgr,
} from "@ohos/windowscene";
import { WindowConstants } from "@ohos/commonconstants";
import { curves } from "@kit.ArkUI";
import sceneSessionManager from '@ohos.sceneSessionManager';
import { SceneBoardStateManager, CoreEventType } from "@ohos/frameworkwrapper/Index";
import { MultiWindowConstants } from './constants/MultiWindowConstants';
import { FloatEdgeBarScreenState, FloatEdgeBarTouchState } from './FloatEdgeBarScreenState';
import { FloatEdgeBarLayoutUtil } from './FloatEdgeBarLayoutUtil';
import { LogDomain, LogHelper } from '@ohos/basicutils';

const TAG = 'SCBFloatManager';
const floatLog = LogHelper.getLogHelper(LogDomain.WINDOW, TAG);
const MINI_FLOAT_ANIM_DURATION = 400;

/** 键盘避让前浮窗布局缓存（位置/位移 + 等比缩放参数） */
class FloatKeyboardAvoidCache {
  posXPx: number = 0;
  posYPx: number = 0;
  widthPx: number = 0;
  heightPx: number = 0;
  renderScaleX: number = 1;
  renderScaleY: number = 1;
  contentScale: number = 1;
  needFloatScale: boolean = false;
  scaleCenterX: string = '0%';
  scaleCenterY: string = '0%';
  translateXVp: number = 0;
  translateYVp: number = 0;
  floatTranslateXVp: number = 0;
  floatTranslateYVp: number = 0;
  floatRecentAnimateFinished: boolean = true;
  floatInRecentFinished: boolean = false;

  constructor(posXPx: number, posYPx: number, widthPx: number, heightPx: number,
    renderScaleX: number, renderScaleY: number, contentScale: number, needFloatScale: boolean,
    scaleCenterX: string = '0%', scaleCenterY: string = '0%',
    translateXVp: number = 0, translateYVp: number = 0,
    floatTranslateXVp: number = 0, floatTranslateYVp: number = 0,
    floatRecentAnimateFinished: boolean = true, floatInRecentFinished: boolean = false) {
    this.posXPx = posXPx;
    this.posYPx = posYPx;
    this.widthPx = widthPx;
    this.heightPx = heightPx;
    this.renderScaleX = renderScaleX;
    this.renderScaleY = renderScaleY;
    this.contentScale = contentScale;
    this.needFloatScale = needFloatScale;
    this.scaleCenterX = scaleCenterX;
    this.scaleCenterY = scaleCenterY;
    this.translateXVp = translateXVp;
    this.translateYVp = translateYVp;
    this.floatTranslateXVp = floatTranslateXVp;
    this.floatTranslateYVp = floatTranslateYVp;
    this.floatRecentAnimateFinished = floatRecentAnimateFinished;
    this.floatInRecentFinished = floatInRecentFinished;
  }
}

export class MiniFloatSizeAndPos {
  baseW: number = 0;
  baseH: number = 0;
  posX: number = 0;
  posY: number = 0;
  posXPx: number = 0;
  posYPx: number = 0;
  screenWidthPx: number = 0;
  screenHeightPx: number = 0;
  rotation: number = 0;

  constructor(baseW: number, baseH: number, posX: number, posY: number, posXPx: number = 0, posYPx: number = 0,
    screenWidthPx: number = 0, screenHeightPx: number = 0, rotation: number = 0) {
    this.baseW = baseW;
    this.baseH = baseH;
    this.posX = posX;
    this.posY = posY;
    this.posXPx = posXPx;
    this.posYPx = posYPx;
    this.screenWidthPx = screenWidthPx;
    this.screenHeightPx = screenHeightPx;
    this.rotation = rotation;
  }

  public matchesScreen(screenProperty: SCBScreenProperty): boolean {
    return this.screenWidthPx === screenProperty.width &&
      this.screenHeightPx === screenProperty.height &&
      this.rotation === screenProperty.rotation;
  }
}

export class FloatClipSizePx {
  floatW: number = 0;
  floatH: number = 0;

  constructor(floatW: number, floatH: number) {
    this.floatW = floatW;
    this.floatH = floatH;
  }
}

export class FloatClipPosVp {
  posX: number = 0;
  posY: number = 0;

  constructor(posX: number, posY: number) {
    this.posX = posX;
    this.posY = posY;
  }
}

export class FloatClipPosPx {
  posXPx: number = 0;
  posYPx: number = 0;

  constructor(posXPx: number, posYPx: number) {
    this.posXPx = posXPx;
    this.posYPx = posYPx;
  }
}

/** 松手瞬间跟手态快照 */
export class MiniFloatFollowHandSnapshot {
  followScale: number = 1;
  transX: number = 0;
  transY: number = 0;
  posX: number = 0;
  posY: number = 0;

  constructor(followScale: number, transX: number, transY: number, posX: number, posY: number) {
    this.followScale = followScale;
    this.transX = transX;
    this.transY = transY;
    this.posX = posX;
    this.posY = posY;
  }
}

/** 贴边缩入目标布局（scale + pos，不改 clip） */
class FloatEdgeDockLayout {
  posX: number = 0;
  posY: number = 0;
  dockScaleX: number = 1;
  dockScaleY: number = 1;
  centerX: string = '0%';
  centerY: string = '0%';

  constructor(posX: number, posY: number, dockScaleX: number, dockScaleY: number,
    centerX: string, centerY: string) {
    this.posX = posX;
    this.posY = posY;
    this.dockScaleX = dockScaleX;
    this.dockScaleY = dockScaleY;
    this.centerX = centerX;
    this.centerY = centerY;
  }
}

export enum FloatEdgeDockSide {
  NONE = 0,
  LEFT = 1,
  RIGHT = 2
}

/** 缩入边栏前布局快照，用于点击恢复 */
export class FloatEdgeDockLayoutCache {
  posX: number = 0;
  posY: number = 0;
  clipWPx: number = 0;
  clipHPx: number = 0;
  isMinFloating: boolean = false;
  needFloatScale: boolean = false;
  contentScale: number = 1;
  sceneAlpha: number = 1;
  borderRadius: number = 0;
  renderScaleX: number = 1;
  renderScaleY: number = 1;
  scaleCenterX: string = '0%';
  scaleCenterY: string = '0%';
  dockSide: FloatEdgeDockSide = FloatEdgeDockSide.NONE;

  constructor(posX: number, posY: number, clipWPx: number, clipHPx: number, isMinFloating: boolean,
    needFloatScale: boolean, contentScale: number, sceneAlpha: number, borderRadius: number,
    renderScaleX: number = 1, renderScaleY: number = 1, scaleCenterX: string = '0%',
    scaleCenterY: string = '0%', dockSide: FloatEdgeDockSide = FloatEdgeDockSide.NONE) {
    this.posX = posX;
    this.posY = posY;
    this.clipWPx = clipWPx;
    this.clipHPx = clipHPx;
    this.isMinFloating = isMinFloating;
    this.needFloatScale = needFloatScale;
    this.contentScale = contentScale;
    this.sceneAlpha = sceneAlpha;
    this.borderRadius = borderRadius;
    this.renderScaleX = renderScaleX;
    this.renderScaleY = renderScaleY;
    this.scaleCenterX = scaleCenterX;
    this.scaleCenterY = scaleCenterY;
    this.dockSide = dockSide;
  }
}

/** 进入多任务前的浮窗布局，用于退出时恢复原形态和原位置 */
class FloatRecentLayoutSnapshot {
  posX: number = 0;
  posY: number = 0;
  clipWPx: number = 0;
  clipHPx: number = 0;
  isMinFloating: boolean = false;
  needFloatScale: boolean = false;
  contentScale: number = 1;
  sceneAlpha: number = 1;
  borderRadius: number = 0;
  renderScaleX: number = 1;
  renderScaleY: number = 1;
  scaleCenterX: string = '0%';
  scaleCenterY: string = '0%';
  translateX: number = 0;
  translateY: number = 0;
  floatTranslateX: number = 0;
  floatTranslateY: number = 0;
  isShowTitleBar: boolean = false;
  containerState: SCBSceneContainerState = SCBSceneContainerState.MINI_FLOAT;
  visualX: number = 0;
  visualY: number = 0;
  visualW: number = 0;
  visualH: number = 0;

  constructor(floatingSession: SCBSceneContainerSession) {
    this.posX = floatingSession.needRenderPos.posX;
    this.posY = floatingSession.needRenderPos.posY;
    this.clipWPx = floatingSession.needRenderClip.clipWidth.getPx();
    this.clipHPx = floatingSession.needRenderClip.clipHeight.getPx();
    this.isMinFloating = floatingSession.floatingParam.isMinFloating;
    this.needFloatScale = floatingSession.floatingParam.needFloatScale;
    this.contentScale = floatingSession.floatingParam.scale;
    this.sceneAlpha = floatingSession.needRenderAlpha.sceneAlpha;
    this.borderRadius = floatingSession.floatingParam.cornerRadius;
    this.renderScaleX = floatingSession.needRenderScale.scaleX;
    this.renderScaleY = floatingSession.needRenderScale.scaleY;
    this.scaleCenterX = floatingSession.needRenderScale.centerX as string;
    this.scaleCenterY = floatingSession.needRenderScale.centerY as string;
    this.translateX = floatingSession.needRenderTranslate.translateX;
    this.translateY = floatingSession.needRenderTranslate.translateY;
    this.floatTranslateX = floatingSession.floatingParam.needRenderTranslate.translateX;
    this.floatTranslateY = floatingSession.floatingParam.needRenderTranslate.translateY;
    this.isShowTitleBar = floatingSession.floatingParam.isShowTitleBar;
    this.containerState = floatingSession.getState();
    const clipWVp = floatingSession.needRenderClip.clipWidth.getVp();
    const clipHVp = floatingSession.needRenderClip.clipHeight.getVp();
    const contentScale = this.needFloatScale && this.contentScale > 0 ? this.contentScale : 1;
    const totalScaleX = contentScale * this.renderScaleX;
    const totalScaleY = contentScale * this.renderScaleY;
    const centerRatioX = FloatRecentLayoutSnapshot.getCenterRatio(this.scaleCenterX);
    const centerRatioY = FloatRecentLayoutSnapshot.getCenterRatio(this.scaleCenterY);
    this.visualX = this.posX + this.translateX + this.floatTranslateX +
      clipWVp * (1 - totalScaleX) * centerRatioX;
    this.visualY = this.posY + this.translateY + this.floatTranslateY +
      clipHVp * (1 - totalScaleY) * centerRatioY;
    this.visualW = clipWVp * totalScaleX;
    this.visualH = clipHVp * totalScaleY;
  }

  private static getCenterRatio(center: string): number {
    if (center === '50%') {
      return 0.5;
    }
    if (center === '100%') {
      return 1;
    }
    return 0;
  }
}

/** 跟手态映射到 float clip 系的入场布局 */
class MiniFloatEntryLayout {
  posXPx: number = 0;
  posYPx: number = 0;
  contentScale: number = 1;

  constructor(posXPx: number, posYPx: number, contentScale: number) {
    this.posXPx = posXPx;
    this.posYPx = posYPx;
    this.contentScale = contentScale;
  }
}

type FloatingSceneToFullCallback = (scbSceneSession: SCBSceneSession, fromDrag: boolean) => void;

export class SCBFloatManager {
  /**
   * Get the singleton of the SCBFloatManager.
   */
  static getInstance(): SCBFloatManager {
    if (!globalThis.SCBFloatManagerInstance) {
      globalThis.SCBFloatManagerInstance = new SCBFloatManager();
    }
    return globalThis.SCBFloatManagerInstance;
  }

  private floatingToFullCallback: FloatingSceneToFullCallback | undefined;

  private edgeDockLayoutCacheMap: Map<number, FloatEdgeDockLayoutCache> = new Map();

  private floatRecentLayoutSnapshotMap: Map<number, FloatRecentLayoutSnapshot> = new Map();

  private floatRecentTransitionTokenMap: Map<number, number> = new Map();

  private edgeBarScreenStateMap: Map<number, FloatEdgeBarScreenState> = new Map();

  private edgeBarRefreshListeners: Map<number, Array<() => void>> = new Map();

  /** screenId → 系统层 SCBFloatEdgeBarOverlay 的 persistentId */
  private floatEdgeBarSystemSessionMap: Map<number, number> = new Map();

  /** 小窗 → 悬浮窗 expand 动画进行中（与上滑归位互斥） */
  private expandingContainerIds: Set<number> = new Set();

  /** 一步小窗入场期间，屏幕旋转须按新屏属性重算最终布局 */
  private enteringMiniFloatContainerIds: Set<number> = new Set();

  /** 入场动画期间发生过屏幕旋转，动画结束时需用新屏布局收敛 */
  private rotatedEnteringMiniFloatContainerIds: Set<number> = new Set();

  /** 键盘避让前浮窗布局缓存（containerId → 原始布局） */
  private keyboardAvoidCacheMap: Map<number, FloatKeyboardAvoidCache> = new Map();

  /** 键盘展示期间：禁止手动调节浮窗大小 */
  private floatKeyboardAvoidShowing: boolean = false;

  private static readonly KEYBOARD_AVOID_GAP_PX: number = 16;
  private static readonly KEYBOARD_AVOID_MIN_HEIGHT_PX: number = 200;
  private static readonly KEYBOARD_AVOID_MIN_SCALE: number = 0.35;
  /** 键盘避让缩放锚点：上方水平居中 */
  private static readonly KEYBOARD_AVOID_SCALE_CENTER_X: string = '50%';
  private static readonly KEYBOARD_AVOID_SCALE_CENTER_Y: string = '0%';

  private constructor() {
  }

  /**
   * 键盘显隐/高度变化时：有重叠则按比例缩小避让，无重叠不改。
   */
  public avoidFloatingWindowsForKeyboard(isKeyboardShow: boolean): void {
    const floatList = SCBScenePanelManager.getInstance().getActiveFloatContainerList(false);
    if (!isKeyboardShow) {
      this.floatKeyboardAvoidShowing = false;
      floatList.forEach((container) => {
        this.restoreFloatKeyboardAvoid(container);
      });
      this.keyboardAvoidCacheMap.clear();
      floatLog.showInfo('avoidFloatingWindowsForKeyboard hide/restore');
      return;
    }
    this.floatKeyboardAvoidShowing = true;
    if (!floatList || floatList.length === 0) {
      floatLog.showInfo('avoidFloatingWindowsForKeyboard skip: no active float');
      return;
    }
    const keyboardSession = SCBKeyboardManager.getInstance().getKeyboardSession();
    const panelRect = keyboardSession?.getKeyboardPanelRealRect();
    if (!panelRect) {
      floatLog.showInfo('avoidFloatingWindowsForKeyboard skip: no panelRect');
      return;
    }
    const keyboardTop = panelRect.top.getPx();
    const keyboardHeight = panelRect.height.getPx();
    if (keyboardHeight <= 0) {
      floatLog.showInfo('avoidFloatingWindowsForKeyboard skip: keyboard height is 0');
      return;
    }
    floatLog.showInfo(`avoidFloatingWindowsForKeyboard show, keyboardTop: ${keyboardTop}, h: ${keyboardHeight}, ` +
      `floatCnt: ${floatList.length}, sessionShowing: ${!!keyboardSession?.isKeyboardShowing()}`);
    floatList.forEach((container) => {
      this.applyFloatKeyboardAvoid(container, keyboardTop);
    });
  }

  /** 键盘拉起期间禁止边缘拖拽缩放浮窗 */
  public isFloatResizeBlockedByKeyboard(): boolean {
    return this.floatKeyboardAvoidShowing;
  }

  private snapshotFloatKeyboardAvoid(container: SCBSceneContainerSession): FloatKeyboardAvoidCache {
    return new FloatKeyboardAvoidCache(
      vp2px(container.needRenderPos.posX),
      vp2px(container.needRenderPos.posY),
      container.needRenderClip.clipWidth.getPx(),
      container.needRenderClip.clipHeight.getPx(),
      container.needRenderScale.scaleX > 0 ? container.needRenderScale.scaleX : 1,
      container.needRenderScale.scaleY > 0 ? container.needRenderScale.scaleY : 1,
      this.getContentScale(container),
      container.floatingParam.needFloatScale,
      (container.needRenderScale.centerX as string) || '0%',
      (container.needRenderScale.centerY as string) || '0%',
      container.needRenderTranslate.translateX,
      container.needRenderTranslate.translateY,
      container.floatingParam.needRenderTranslate.translateX,
      container.floatingParam.needRenderTranslate.translateY,
      container.floatingParam.floatRecentAnimateFinished,
      container.floatingParam.floatInRecentFinished);
  }

  private getScaleCenterRatio(center: string | number | undefined): number {
    if (center === '50%' || center === 0.5) {
      return 0.5;
    }
    if (center === '100%' || center === 1) {
      return 1;
    }
    return 0;
  }

  /** 视觉矩形（vp）：兼容 phone 的 pos=0 + needRenderTranslate 布局 */
  private getFloatVisualRectVp(container: SCBSceneContainerSession): [number, number, number, number] {
    const clipWVp = container.needRenderClip.clipWidth.getVp();
    const clipHVp = container.needRenderClip.clipHeight.getVp();
    const renderScaleX = container.needRenderScale.scaleX > 0 ? container.needRenderScale.scaleX : 1;
    const renderScaleY = container.needRenderScale.scaleY > 0 ? container.needRenderScale.scaleY : 1;
    const contentScale = this.getContentScale(container);
    const totalScaleX = renderScaleX * contentScale;
    const totalScaleY = renderScaleY * contentScale;
    const centerRatioX = this.getScaleCenterRatio(container.needRenderScale.centerX as string | number);
    const centerRatioY = this.getScaleCenterRatio(container.needRenderScale.centerY as string | number);
    let visualX = container.needRenderPos.posX + container.needRenderTranslate.translateX +
      container.floatingParam.needRenderTranslate.translateX + clipWVp * (1 - totalScaleX) * centerRatioX;
    let visualY = container.needRenderPos.posY + container.needRenderTranslate.translateY +
      container.floatingParam.needRenderTranslate.translateY + clipHVp * (1 - totalScaleY) * centerRatioY;
    // 多任务补偿分支按(0,0)缩放中心额外平移；centerX=50% 时 UI 已不再叠加该补偿
    if (container.isFloat && container.isActive &&
      (!container.floatingParam.floatRecentAnimateFinished || container.floatingParam.floatInRecentFinished) &&
      centerRatioX !== 0.5) {
      visualX += clipWVp * (1 - renderScaleX) / 2;
      visualY += clipHVp * (1 - renderScaleY) / 2;
    }
    return [visualX, visualY, clipWVp * totalScaleX, clipHVp * totalScaleY];
  }

  private getVisualHeightPx(container: SCBSceneContainerSession): number {
    const visual = this.getFloatVisualRectVp(container);
    return vp2px(visual[3]);
  }

  private applyFloatKeyboardAvoid(container: SCBSceneContainerSession, keyboardTop: number): void {
    if (!container?.isFloat || !container.mainSession) {
      return;
    }
    const visual = this.getFloatVisualRectVp(container);
    const visualTopPx = vp2px(visual[1]);
    const visualBottomPx = visualTopPx + vp2px(visual[3]);
    const visualCenterXVp = visual[0] + visual[2] / 2;
    const limitBottom = keyboardTop - SCBFloatManager.KEYBOARD_AVOID_GAP_PX;
    if (visualBottomPx <= limitBottom) {
      floatLog.showInfo(`[SCBFloat] keyboard avoid skip(no overlap) container:${container.containerId} ` +
        `bottom:${visualBottomPx} limit:${limitBottom} visualTop:${visualTopPx}`);
      return;
    }

    if (!this.keyboardAvoidCacheMap.has(container.containerId)) {
      this.keyboardAvoidCacheMap.set(container.containerId, this.snapshotFloatKeyboardAvoid(container));
    }
    const cache = this.keyboardAvoidCacheMap.get(container.containerId);
    if (!cache) {
      return;
    }

    // 以避让前基准尺寸 + 当前视觉位置计算：必要时上移，再等比缩小 renderScale
    const baseVisualHPx = cache.heightPx * cache.renderScaleY * cache.contentScale;
    let targetTopPx = visualTopPx;
    let availableHPx = limitBottom - targetTopPx;
    if (availableHPx < SCBFloatManager.KEYBOARD_AVOID_MIN_HEIGHT_PX) {
      targetTopPx = Math.max(0, limitBottom - SCBFloatManager.KEYBOARD_AVOID_MIN_HEIGHT_PX);
      availableHPx = limitBottom - targetTopPx;
    }
    if (baseVisualHPx <= 0 || availableHPx <= 0) {
      floatLog.showWarn(`[SCBFloat] keyboard avoid abort container:${container.containerId} ` +
        `baseH:${baseVisualHPx} avail:${availableHPx}`);
      return;
    }

    let scaleRatio = availableHPx / baseVisualHPx;
    if (scaleRatio >= 1) {
      // 仅需上移即可（相对基准高度未超出）
      scaleRatio = 1;
    }
    scaleRatio = Math.max(scaleRatio, SCBFloatManager.KEYBOARD_AVOID_MIN_SCALE);
    const newRenderScale = cache.renderScaleX * scaleRatio;
    const newVisualHPx = baseVisualHPx * scaleRatio;
    // 缩放后若仍略超，再微调 top
    if (targetTopPx + newVisualHPx > limitBottom) {
      targetTopPx = Math.max(0, limitBottom - newVisualHPx);
    }

    const clipWVp = px2vp(cache.widthPx);
    // phone 常把位置放在 needRenderTranslate 且默认缩放中心(0,0)；先压平到 pos，再设上方水平居中锚点
    container.needRenderTranslate.setTranslateXWithDfx(0, TAG, 'updateContainerRect');
    container.needRenderTranslate.setTranslateYWithDfx(0, TAG, 'updateContainerRect');
    container.floatingParam.needRenderTranslate.setTranslateX(0);
    container.floatingParam.needRenderTranslate.setTranslateY(0);
    // 走 needRenderTranslate 分支，避免多任务(0,0)补偿把 50% 锚点抵消成左上缩放
    container.floatingParam.floatRecentAnimateFinished = true;
    container.floatingParam.floatInRecentFinished = false;
    // centerX=50% 时 posX 对齐未缩放 clip 中心，保证水平居中；centerY=0% 时 posY=视觉顶
    const targetPosXVp = visualCenterXVp - clipWVp / 2;
    const targetPosYVp = px2vp(targetTopPx);

    floatLog.showWarn(`[SCBFloat] keyboard avoid scale container:${container.containerId} ` +
      `posY ${visualTopPx}->${targetTopPx}, renderScale ${cache.renderScaleX}->${newRenderScale}, ` +
      `ratio:${scaleRatio}, center:50%/0%`);
    container.needRenderPos.setPosXWithDfx(targetPosXVp, TAG, 'updateContainerRect');
    container.needRenderPos.setPosYWithDfx(targetPosYVp, TAG, 'updateContainerRect');
    container.needRenderScale.centerX = SCBFloatManager.KEYBOARD_AVOID_SCALE_CENTER_X;
    container.needRenderScale.centerY = SCBFloatManager.KEYBOARD_AVOID_SCALE_CENTER_Y;
    container.needRenderScale.setScaleX(newRenderScale);
    container.needRenderScale.setScaleY(newRenderScale);
    // clip / WMS 尺寸保持避让前基准，视觉避让靠等比 scale
    container.needRenderClip.setClipWidth(cache.widthPx);
    container.needRenderClip.setClipHeight(cache.heightPx);
    container.width = new ScbNumber(cache.widthPx);
    container.height = new ScbNumber(cache.heightPx);
    if (cache.needFloatScale) {
      container.floatingParam.needFloatScale = true;
      container.updateScaleForFloat(cache.contentScale, false);
    }
    this.syncFloatWindowRect(container, vp2px(targetPosXVp), targetTopPx, cache.widthPx, cache.heightPx);
    this.updateSubSession(container);
  }

  private restoreFloatKeyboardAvoid(container: SCBSceneContainerSession): void {
    const cache = this.keyboardAvoidCacheMap.get(container.containerId);
    if (!cache || !container?.mainSession) {
      return;
    }
    floatLog.showWarn(`[SCBFloat] keyboard avoid restore container:${container.containerId}`);
    container.needRenderPos.setPosXWithDfx(px2vp(cache.posXPx), TAG, 'updateContainerRect');
    container.needRenderPos.setPosYWithDfx(px2vp(cache.posYPx), TAG, 'updateContainerRect');
    container.needRenderTranslate.setTranslateXWithDfx(cache.translateXVp, TAG, 'updateContainerRect');
    container.needRenderTranslate.setTranslateYWithDfx(cache.translateYVp, TAG, 'updateContainerRect');
    container.floatingParam.needRenderTranslate.setTranslateX(cache.floatTranslateXVp);
    container.floatingParam.needRenderTranslate.setTranslateY(cache.floatTranslateYVp);
    container.floatingParam.floatRecentAnimateFinished = cache.floatRecentAnimateFinished;
    container.floatingParam.floatInRecentFinished = cache.floatInRecentFinished;
    container.needRenderClip.setClipWidth(cache.widthPx);
    container.needRenderClip.setClipHeight(cache.heightPx);
    container.width = new ScbNumber(cache.widthPx);
    container.height = new ScbNumber(cache.heightPx);
    container.needRenderScale.centerX = cache.scaleCenterX;
    container.needRenderScale.centerY = cache.scaleCenterY;
    container.needRenderScale.setScaleX(cache.renderScaleX);
    container.needRenderScale.setScaleY(cache.renderScaleY);
    container.floatingParam.needFloatScale = cache.needFloatScale;
    container.updateScaleForFloat(cache.needFloatScale ? cache.contentScale : 1, false);
    this.syncFloatWindowRect(container, cache.posXPx, cache.posYPx, cache.widthPx, cache.heightPx);
    this.updateSubSession(container);
    this.keyboardAvoidCacheMap.delete(container.containerId);
  }

  public isFloatExpandInProgress(floatingSession: SCBSceneContainerSession): boolean {
    if (!this.expandingContainerIds.has(floatingSession.containerId)) {
      return false;
    }
    // expand 异常中断回到小窗态时，清除陈旧标记避免永久阻塞归位
    if (floatingSession.floatingParam.isMinFloating) {
      this.expandingContainerIds.delete(floatingSession.containerId);
      return false;
    }
    return true;
  }

  private markFloatExpandStart(floatingSession: SCBSceneContainerSession): void {
    this.expandingContainerIds.add(floatingSession.containerId);
  }

  private markFloatExpandEnd(floatingSession: SCBSceneContainerSession): void {
    this.expandingContainerIds.delete(floatingSession.containerId);
  }

  public isMiniFloatEntering(floatingSession: SCBSceneContainerSession): boolean {
    return this.enteringMiniFloatContainerIds.has(floatingSession.containerId);
  }

  private clearMiniFloatEntering(floatingSession: SCBSceneContainerSession): void {
    this.enteringMiniFloatContainerIds.delete(floatingSession.containerId);
    this.rotatedEnteringMiniFloatContainerIds.delete(floatingSession.containerId);
  }

  private nextFloatRecentTransitionToken(containerId: number): number {
    const token = (this.floatRecentTransitionTokenMap.get(containerId) ?? 0) + 1;
    this.floatRecentTransitionTokenMap.set(containerId, token);
    return token;
  }

  private isCurrentFloatRecentTransition(containerId: number, token: number): boolean {
    return this.floatRecentTransitionTokenMap.get(containerId) === token;
  }

  /** 完整悬浮窗上滑归位前：同步 scale/锚点/位移，勿用 animateTo 以免打断其它动效 */
  private syncFullFloatVisualForNormalize(floatingSession: SCBSceneContainerSession): void {
    if (floatingSession.floatingParam.isMinFloating) {
      return;
    }
    floatingSession.floatingParam.isInFullHotspot = false;
    floatingSession.floatingParam.isFloatDragging = false;
    floatingSession.floatingParam.isFloatEdgeDrag = false;
    floatingSession.floatingParam.isEdgeBarRestoring = false;
    floatingSession.floatingParam.floatInRecentFinished = false;
    floatingSession.floatingParam.floatRecentAnimateFinished = true;
    floatingSession.floatingParam.needFloatScale = false;
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);
    floatingSession.updateScaleForFloat(1, false);
    floatingSession.needRenderScale.setScaleX(1);
    floatingSession.needRenderScale.setScaleY(1);
    floatingSession.needRenderScale.centerX = '0%';
    floatingSession.needRenderScale.centerY = '0%';
  }

  public bindFloatEdgeBarSystemSession(persistentId: number, screenId: number): void {
    this.floatEdgeBarSystemSessionMap.set(screenId, persistentId);
  }

  /** overlay aboutToAppear / dock / restore / 屏幕旋转 统一入口 */
  public publishEdgeBarState(screenProperty: SCBScreenProperty): void {
    this.syncEdgeBarOverlayBridge(screenProperty);
  }

  /** 屏幕旋转后：重排入场小窗及贴边 session，并重建边栏热区/视觉 */
  public onScreenRotation(screenProperty: SCBScreenProperty): void {
    const list = SCBScenePanelManager.getInstance(screenProperty).getFloatingSessionList();
    let hasMinimizedBar = false;
    for (let i = 0; i < list.length; i++) {
      const session = list[i];
      if (session === undefined || session === null) {
        continue;
      }
      if (session.floatingParam.isMinimized) {
        hasMinimizedBar = true;
        this.refreshMinimizedFloatLayoutForScreen(session, screenProperty);
      } else if (session.floatingParam.isMinFloating && this.isMiniFloatEntering(session)) {
        this.rotatedEnteringMiniFloatContainerIds.add(session.containerId);
        const miniLayout = this.calcMiniFloatSizeAndPos(screenProperty);
        this.applyMiniFloatLayout(session, miniLayout, this.calcMiniContentScale());
      }
    }
    if (hasMinimizedBar) {
      this.publishEdgeBarState(screenProperty);
    }
  }

  /** @deprecated 使用 publishEdgeBarState */
  public refreshEdgeBarOverlay(screenProperty: SCBScreenProperty): void {
    this.publishEdgeBarState(screenProperty);
  }

  private getFloatEdgeBarSystemSession(screenProperty: SCBScreenProperty): SCBSystemSceneSession | null {
    const persistentId = this.floatEdgeBarSystemSessionMap.get(screenProperty.screenId);
    if (persistentId === undefined || persistentId === null) {
      return null;
    }
    const sysSession = SCBSceneSessionManager.getInstance().getSystemSceneSessionWithId(persistentId,
      screenProperty.screenId);
    if (sysSession === undefined || sysSession === null) {
      return null;
    }
    return sysSession;
  }

  /** 系统层 session 必须 visible + active，transform 外层才会渲染 */
  private ensureFloatEdgeBarSystemSessionReady(screenProperty: SCBScreenProperty, hasBars: boolean): void {
    const sysSession = this.getFloatEdgeBarSystemSession(screenProperty);
    if (sysSession === null) {
      return;
    }
    this.syncFloatEdgeBarSystemSessionRect(screenProperty);
    sysSession.setVisibility(true);
    sysSession.setActive(true);
    sysSession.setSessionTouchable(hasBars);
  }

  /** 系统层 overlay 须铺满当前屏，否则边栏拖至屏底会被父容器裁切 */
  private syncFloatEdgeBarSystemSessionRect(screenProperty: SCBScreenProperty): void {
    const sysSession = this.getFloatEdgeBarSystemSession(screenProperty);
    if (sysSession === null) {
      return;
    }
    sysSession.updateRectInPx(0, 0, screenProperty.width, screenProperty.height);
  }

  private updateFloatEdgeBarResponseRegion(screenProperty: SCBScreenProperty): void {
    const sysSession = this.getFloatEdgeBarSystemSession(screenProperty);
    if (sysSession === null) {
      return;
    }
    const bars = this.getEdgeBarScreenState(screenProperty.screenId).bars;
    if (bars.length === 0) {
      sysSession.setResponseRegion([]);
      return;
    }
    const regions: Array<Rectangle> = [];
    for (let i = 0; i < bars.length; i++) {
      const bar = bars[i];
      const region: Rectangle = {
        x: vp2px(FloatEdgeBarLayoutUtil.getBarPosX(bar.dockSide, screenProperty)),
        y: vp2px(bar.posY),
        width: vp2px(FloatEdgeBarLayoutUtil.getTouchStackWidth()),
        height: vp2px(MultiWindowConstants.FLOAT_EDGE_BAR_HEIGHT_VP)
      };
      regions.push(region);
    }
    sysSession.setResponseRegion(regions);
  }

  public getEdgeBarScreenState(screenId: number): FloatEdgeBarScreenState {
    let state = this.edgeBarScreenStateMap.get(screenId);
    if (state === undefined || state === null) {
      state = new FloatEdgeBarScreenState();
      this.edgeBarScreenStateMap.set(screenId, state);
    }
    return state;
  }

  public getEdgeBarTouchStates(screenId: number): FloatEdgeBarTouchState[] {
    return this.getEdgeBarScreenState(screenId).bars.slice();
  }

  public registerEdgeBarRefreshListener(screenId: number, listener: () => void): void {
    let listeners = this.edgeBarRefreshListeners.get(screenId);
    if (listeners === undefined || listeners === null) {
      listeners = [];
      this.edgeBarRefreshListeners.set(screenId, listeners);
    }
    listeners.push(listener);
  }

  public unregisterEdgeBarRefreshListener(screenId: number, listener: () => void): void {
    const listeners = this.edgeBarRefreshListeners.get(screenId);
    if (listeners === undefined || listeners === null) {
      return;
    }
    this.edgeBarRefreshListeners.set(screenId,
      listeners.filter((item: () => void) => item !== listener));
  }

  private notifyEdgeBarRefreshListeners(screenId: number): void {
    const listeners = this.edgeBarRefreshListeners.get(screenId);
    if (listeners === undefined || listeners === null) {
      return;
    }
    for (let i = 0; i < listeners.length; i++) {
      listeners[i]();
    }
  }

  public registerFloatingSceneToFullCallback(callback: FloatingSceneToFullCallback): void {
    this.floatingToFullCallback = callback;
  }

  /** 拖动落位至状态栏后松手，触发全屏；返回 true 表示已接管后续流程 */
  public tryDragToFullOnRelease(containerSession: SCBSceneContainerSession): boolean {
    if (!containerSession.floatingParam.isInFullHotspot) {
      return false;
    }
    return this.expandFloatToFull(containerSession, true);
  }

  /** 标题栏全屏按钮或拖动落位：触发浮窗 → 全屏 */
  public expandFloatToFull(containerSession: SCBSceneContainerSession, fromDrag: boolean = false): boolean {
    const primarySession = containerSession.primarySession;
    if (!primarySession || !this.floatingToFullCallback) {
      containerSession.floatingParam.isInFullHotspot = false;
      return false;
    }
    this.prepareContainerForFloatToFull(containerSession);
    this.floatingToFullCallback(primarySession as SCBSceneSession, fromDrag);
    return true;
  }

  private prepareContainerForFloatToFull(containerSession: SCBSceneContainerSession): void {
    this.clearMiniFloatEntering(containerSession);
    if (containerSession.floatingParam.isMinFloating) {
      containerSession.floatingParam.isMinFloating = false;
      this.setMiniFloatAppInteractionEnabled(containerSession, true);
    }
    if (containerSession.floatingParam.isMinimized) {
      containerSession.floatingParam.isMinimized = false;
      containerSession.floatingParam.edgeDockSide = FloatEdgeDockSide.NONE;
      containerSession.floatingParam.edgeBarPosY = 0;
      containerSession.floatingParam.isEdgeBarRestoring = false;
      this.edgeDockLayoutCacheMap.delete(containerSession.containerId);
      this.syncEdgeBarOverlayBridge(containerSession.screenProperty);
    }
    containerSession.floatingParam.needFloatScale = false;
    containerSession.floatingParam.isInFullHotspot = false;
    containerSession.floatingParam.isFloatDragging = false;
    containerSession.needRenderTranslate.setTranslateX(0);
    containerSession.needRenderTranslate.setTranslateY(0);
    containerSession.floatingParam.needRenderTranslate.setTranslateX(0);
    containerSession.floatingParam.needRenderTranslate.setTranslateY(0);
    containerSession.updateScaleForFloat(1, false);
    containerSession.needRenderScale.setScaleX(1);
    containerSession.needRenderScale.setScaleY(1);
    containerSession.needRenderScale.centerX = '0%';
    containerSession.needRenderScale.centerY = '0%';
    this.syncUnclearableInRecentForEdgeDock(containerSession);
  }

  /** 仅贴边边栏（isMinimized）时最近任务不可清；其余浮窗/小窗/全屏可正常清理 */
  private syncUnclearableInRecentForEdgeDock(floatingSession: SCBSceneContainerSession): void {
    const sceneInfo = floatingSession.primarySession?.sceneInfo;
    if (sceneInfo) {
      sceneInfo.isUnclearableInRecent = floatingSession.floatingParam.isMinimized;
    }
  }

  /** 是否已有占用位的浮窗/小窗（含贴边 isMinimized；不含已关闭/已终止） */
  public hasOccupyingFloatSession(screenProperty: SCBScreenProperty): boolean {
    const list = SCBScenePanelManager.getInstance(screenProperty).getFloatingSessionList();
    for (let i = 0; i < list.length; i++) {
      const session = list[i];
      if (session !== undefined && session !== null && !session.floatingParam.isFloatingSceneClosed()) {
        return true;
      }
    }
    return false;
  }

  public isLandscapeFloat(screenProperty?: SCBScreenProperty): boolean {
    if (!screenProperty) {
      return false;
    }
    return screenProperty.width > screenProperty.height;
  }

  private updateSubSession(containerSession: SCBSceneContainerSession): void {
    if (containerSession.primarySession instanceof SCBSceneSession) {
      let primarySession: SCBSceneSession = containerSession.primarySession as SCBSceneSession;
      primarySession.subSessionList.forEach((item) => {
        item.notifyParentRectChange(primarySession.currRect, sceneSessionManager.SessionSizeChangeReason.UNDEFINED,
          primarySession.sceneInfo.screenId);
      });
    }
  }

  /** 小窗内容相对悬浮窗的等比缩放系数（clip 同悬浮窗，仅内容缩小） */
  public calcMiniContentScale(): number {
    return MultiWindowConstants.MINI_FLOAT_WIDTH_RATIO / FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO;
  }

  /** 预览框 / 落位热区用的视觉小窗尺寸（= 悬浮窗 clip × miniContentScale） */
  public calcMiniFloatBorderRadiusVp(): number {
    return FloatingSceneCommonStyle.CORNER_RADIUS * this.calcMiniContentScale();
  }

  public getStatusBarHeightVp(): number {
    const statusBarH = windowMgr.getWindowPosition(WindowConstants.WINDOW_NAME_STATUS_BAR).height;
    return px2vp(statusBarH);
  }

  /** 小窗/预览/提示图标统一上边距：状态栏高度 + MINI_FLOAT_TOP_MARGIN_VP */
  public calcMiniFloatAnchorTopVp(): number {
    return this.getStatusBarHeightVp() + MultiWindowConstants.MINI_FLOAT_TOP_MARGIN_VP;
  }

  public calcFloatClipSizePx(screenProperty: SCBScreenProperty): FloatClipSizePx {
    const floatW = screenProperty.width * FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO;
    const floatH = screenProperty.width < screenProperty.height ?
      floatW / FloatingScenePortraitStyle.ASPECT_RATIO :
      floatW * FloatingScenePortraitStyle.ASPECT_RATIO;
    return new FloatClipSizePx(floatW, floatH);
  }

  public calcMiniFloatSizeAndPos(screenProperty: SCBScreenProperty): MiniFloatSizeAndPos {
    const floatClipSize = this.calcFloatClipSizePx(screenProperty);
    const floatW = floatClipSize.floatW;
    const floatH = floatClipSize.floatH;
    const miniScale = this.calcMiniContentScale();
    const baseW = floatW * miniScale;
    const baseH = floatH * miniScale;
    const rightMarginPx = vp2px(MultiWindowConstants.MINI_FLOAT_RIGHT_MARGIN_VP);
    const posXPx = screenProperty.width - baseW - rightMarginPx;
    const posYPx = vp2px(this.calcMiniFloatAnchorTopVp());
    const posX = px2vp(posXPx);
    const posY = px2vp(posYPx);
    return new MiniFloatSizeAndPos(baseW, baseH, posX, posY, posXPx, posYPx,
      screenProperty.width, screenProperty.height, screenProperty.rotation);
  }

  /** 小窗 clip 左上角（px），与预览框一致；缩放中心为 0% 时视觉左上角即 clip 位置 */
  private calcMiniVisualClipPosPx(miniVisual: MiniFloatSizeAndPos): FloatClipPosPx {
    return new FloatClipPosPx(miniVisual.posXPx, miniVisual.posYPx);
  }

  /** 小窗 clip 左上角（vp），与预览框一致 */
  private calcMiniVisualClipPosVp(miniVisual: MiniFloatSizeAndPos): FloatClipPosVp {
    return new FloatClipPosVp(miniVisual.posX, miniVisual.posY);
  }

  private calcFloatCenterPosPx(screenProperty: SCBScreenProperty, floatW: number,
    floatH: number): FloatClipPosPx {
    return new FloatClipPosPx(
      (screenProperty.width - floatW) / 2,
      (screenProperty.height - floatH) / 2);
  }

  private calcFloatCenterPosVp(screenProperty: SCBScreenProperty, floatW: number,
    floatH: number): FloatClipPosVp {
    const centerPosPx = this.calcFloatCenterPosPx(screenProperty, floatW, floatH);
    return new FloatClipPosVp(px2vp(centerPosPx.posXPx), px2vp(centerPosPx.posYPx));
  }

  /**
   * 将 WMS 窗口尺寸同步为悬浮窗 clip（与 Dock 进浮窗一致），避免全屏 buffer 被小 clip 裁切。
   */
  private syncFloatWindowRect(floatingSession: SCBSceneContainerSession, posXPx: number, posYPx: number,
    floatW: number, floatH: number): void {
    const session = floatingSession.mainSession;
    if (!session) {
      return;
    }
    const primaryRect = session.currRect.copy();
    session.updateRect(
      new ScbNumber(posXPx), new ScbNumber(posYPx),
      new ScbNumber(floatW), new ScbNumber(floatH),
      sceneSessionManager.SessionSizeChangeReason.RESIZE);
    floatingSession.updateSubSessionRectForFloat(primaryRect);
  }

  /** clip 与目标不一致时对齐 UI clip + WMS（旋转后贴边恢复前必调） */
  private alignFloatClipIfMismatch(floatingSession: SCBSceneContainerSession,
    targetClipWPx: number, targetClipHPx: number, posXPx: number, posYPx: number): void {
    if (floatingSession.needRenderClip.clipWidth.getPx() === targetClipWPx &&
      floatingSession.needRenderClip.clipHeight.getPx() === targetClipHPx) {
      return;
    }
    floatingSession.needRenderClip.setClipWidth(targetClipWPx);
    floatingSession.needRenderClip.setClipHeight(targetClipHPx);
    this.syncFloatWindowRect(floatingSession, posXPx, posYPx, targetClipWPx, targetClipHPx);
    this.updateSubSession(floatingSession);
  }

  /**
   * 一步小窗布局：clip 与悬浮窗同尺寸，currRect 同步为浮窗尺寸；视觉小窗由 UI 层 contentScale 实现。
   */
  private applyFloatClipLayout(floatingSession: SCBSceneContainerSession, clipPosXPx: number, clipPosYPx: number,
    floatW: number, floatH: number, contentScale: number): void {
    floatingSession.floatingParam.needFloatScale = true;
    floatingSession.needRenderClip.setClipWidth(floatW);
    floatingSession.needRenderClip.setClipHeight(floatH);
    floatingSession.needRenderPos.setPosX(px2vp(clipPosXPx));
    floatingSession.needRenderPos.setPosY(px2vp(clipPosYPx));
    floatingSession.needRenderScale.setScaleX(1);
    floatingSession.needRenderScale.setScaleY(1);
    floatingSession.needRenderScale.centerX = '0%';
    floatingSession.needRenderScale.centerY = '0%';
    this.syncFloatWindowRect(floatingSession, clipPosXPx, clipPosYPx, floatW, floatH);
    // 仅 UI 层缩放，WMS 保持浮窗分辨率，避免与 getScaleRatio 双重缩放
    floatingSession.updateScaleForFloat(contentScale, false);
    floatingSession.needRenderBorderRadius.setBorderRadius(FloatingSceneCommonStyle.CORNER_RADIUS);
    floatingSession.floatingParam.cornerRadius = FloatingSceneCommonStyle.CORNER_RADIUS;
    this.updateSubSession(floatingSession);
  }

  /**
   * 一步小窗落位布局（clip + currRect 同步，contentScale 控制视觉尺寸）。
   */
  public applyMiniFloatLayout(floatingSession: SCBSceneContainerSession, miniVisual: MiniFloatSizeAndPos,
    contentScale: number): void {
    const screenProperty = floatingSession.screenProperty;
    const floatClipSize = this.calcFloatClipSizePx(screenProperty);
    const floatW = floatClipSize.floatW;
    const floatH = floatClipSize.floatH;
    const clipPosPx = this.calcMiniVisualClipPosPx(miniVisual);
    this.applyFloatClipLayout(floatingSession, clipPosPx.posXPx, clipPosPx.posYPx, floatW, floatH, contentScale);
  }

  /**
   * 一步小窗进入前清除跟手平移，保留可见性；缩放由小窗专属动画接管。
   */
  private resetFollowHandTransforms(floatingSession: SCBSceneContainerSession): void {
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);
    floatingSession.needRenderShowInRecent.setShowInRecentWithDfx(false, TAG, 'resetFollowHandTransforms');
  }

  private prepareContainerForFloatEntry(floatingSession: SCBSceneContainerSession): void {
    this.resetFollowHandTransforms(floatingSession);
    floatingSession.needRenderScale.setScaleX(1);
    floatingSession.needRenderScale.setScaleY(1);
    floatingSession.needRenderScale.centerX = '0%';
    floatingSession.needRenderScale.centerY = '0%';
    floatingSession.needRenderAlpha.setNeedRenderAlpha(1);
  }

  public captureFollowHandSnapshot(floatingSession: SCBSceneContainerSession): MiniFloatFollowHandSnapshot {
    return new MiniFloatFollowHandSnapshot(
      floatingSession.needRenderScale.scaleX,
      floatingSession.needRenderTranslate.translateX,
      floatingSession.needRenderTranslate.translateY,
      floatingSession.needRenderPos.posX,
      floatingSession.needRenderPos.posY);
  }

  /**
   * 跟手 fullscreen（中心缩放 + 平移）→ float clip（左上角 + contentScale）首帧布局。
   */
  private calcEntryLayoutFromFollowHand(screenProperty: SCBScreenProperty, floatW: number,
    snapshot: MiniFloatFollowHandSnapshot): MiniFloatEntryLayout {
    const screenWVp = px2vp(screenProperty.width);
    const screenHVp = px2vp(screenProperty.height);
    const followScale = snapshot.followScale > 0 ? snapshot.followScale : 1;
    const floatWVp = px2vp(floatW);
    const visualLeftVp = snapshot.posX + snapshot.transX + screenWVp * (1 - followScale) / 2;
    const visualTopVp = snapshot.posY + snapshot.transY + screenHVp * (1 - followScale) / 2;
    let contentScale = followScale * screenWVp / floatWVp;
    if (contentScale > 1) {
      contentScale = 1;
    }
    return new MiniFloatEntryLayout(vp2px(visualLeftVp), vp2px(visualTopVp), contentScale);
  }

  /** 小窗模式下禁止应用内交互，仅允许拖动/点击展开 */
  public setMiniFloatAppInteractionEnabled(floatingSession: SCBSceneContainerSession, enabled: boolean): void {
    floatingSession.mainSession?.setSessionTouchable(enabled);
  }

  /** 拖动小窗后同步 WMS：尺寸沿用当前 clip，避免 rotateFloating 互换后与 calcFloatClipSizePx 不一致导致裁切 */
  public syncMiniFloatPosition(floatingSession: SCBSceneContainerSession): void {
    const floatW = floatingSession.needRenderClip.clipWidth.getPx();
    const floatH = floatingSession.needRenderClip.clipHeight.getPx();
    const posXPx = vp2px(floatingSession.needRenderPos.posX);
    const posYPx = vp2px(floatingSession.needRenderPos.posY);
    this.syncFloatWindowRect(floatingSession, posXPx, posYPx, floatW, floatH);
  }

  public startMiniFloatWithAnimator(floatingSession: SCBSceneContainerSession,
    layoutOverride?: MiniFloatSizeAndPos, releaseSnapshot?: MiniFloatFollowHandSnapshot): void {
    const screenProperty = floatingSession.screenProperty;
    const snapshot = releaseSnapshot ?? this.captureFollowHandSnapshot(floatingSession);
    const blurSession = SCBScenePanelManager.getInstance(screenProperty).getBackgroundBlurSession();
    SCBScenePanelManager.getInstance(screenProperty).raiseSceneToTop(floatingSession);
    floatingSession.requestActivation(true);
    SceneBoardStateManager.getInstance().consumeEvent(CoreEventType.OPEN_APP);
    floatingSession.floatingParam.isMinFloating = true;
    floatingSession.changeState(SCBSceneContainerState.MINI_FLOAT);
    this.setMiniFloatAppInteractionEnabled(floatingSession, false);
    this.enteringMiniFloatContainerIds.add(floatingSession.containerId);

    this.prepareContainerForFloatEntry(floatingSession);
    let miniVisual = layoutOverride ?? this.calcMiniFloatSizeAndPos(screenProperty);
    if (layoutOverride && !layoutOverride.matchesScreen(screenProperty)) {
      floatLog.showWarn(`layoutOverride mismatch, recalc rot=${layoutOverride.rotation}->` +
        `${screenProperty.rotation}`);
      miniVisual = this.calcMiniFloatSizeAndPos(screenProperty);
    }

    const miniScale = this.calcMiniContentScale();
    const floatClipSize = this.calcFloatClipSizePx(screenProperty);
    const floatW = floatClipSize.floatW;
    const floatH = floatClipSize.floatH;
    const entryLayout = this.calcEntryLayoutFromFollowHand(screenProperty, floatW, snapshot);
    const targetClipPos = this.calcMiniVisualClipPosVp(miniVisual);
    const targetClipPosPx = this.calcMiniVisualClipPosPx(miniVisual);

    // 首帧承接松手跟手态，再动画到落位小窗
    animateToImmediately({ duration: 0 }, () => {
      this.applyFloatClipLayout(floatingSession, entryLayout.posXPx, entryLayout.posYPx, floatW, floatH,
        entryLayout.contentScale);
    });

    animateTo({
      duration: MINI_FLOAT_ANIM_DURATION,
      curve: curves.springMotion(StartAndExitUtil.getResponse(StartAndExitResponse.NORMAL_START), 1.157, 0),
      onFinish: () => {
        blurSession.setBgBlurScale(0, 'enterMiniFloatView');
        const rotatedDuringEntry = this.rotatedEnteringMiniFloatContainerIds.has(floatingSession.containerId);
        if (rotatedDuringEntry && floatingSession.floatingParam.isMinFloating &&
          !floatingSession.floatingParam.isMinimized) {
          // 入场期间可能已横转竖，必须用当前屏幕同时校正 clip、位置和 WMS rect。
          const currentLayout = this.calcMiniFloatSizeAndPos(floatingSession.screenProperty);
          this.applyMiniFloatLayout(floatingSession, currentLayout, miniScale);
        } else if (floatingSession.floatingParam.isMinFloating && !floatingSession.floatingParam.isMinimized) {
          this.syncFloatWindowRect(floatingSession, targetClipPosPx.posXPx, targetClipPosPx.posYPx, floatW, floatH);
        }
        this.clearMiniFloatEntering(floatingSession);
        floatingSession.requestActivation(true);
        SCBKeyboardManager.getInstance().notifyKeyboardAboveFloatContainerStateChange(false);
      }
    }, () => {
      floatingSession.updateScaleForFloat(miniScale, false);
      floatingSession.needRenderPos.setPosX(targetClipPos.posX);
      floatingSession.needRenderPos.setPosY(targetClipPos.posY);
      blurSession.setBgBlurScale(0, 'enterMiniFloatView');
    });
  }

  public expandMiniFloatToFloat(floatingSession: SCBSceneContainerSession) {
    if (!floatingSession.floatingParam.isMinFloating || this.isFloatExpandInProgress(floatingSession)) {
      return;
    }
    this.clearMiniFloatEntering(floatingSession);
    const screenProperty = floatingSession.screenProperty;
    const floatClipSize = this.calcFloatClipSizePx(screenProperty);
    const floatW = floatClipSize.floatW;
    const floatH = floatClipSize.floatH;
    const centerPos = this.calcFloatCenterPosVp(screenProperty, floatW, floatH);
    const centerPosPx = this.calcFloatCenterPosPx(screenProperty, floatW, floatH);
    const curPosXPx = vp2px(floatingSession.needRenderPos.posX);
    const curPosYPx = vp2px(floatingSession.needRenderPos.posY);

    // 旋转后 clip 可能为互换值：先对齐 clip/WMS（不改 content scale），保证绘制/热区；scale 仍由动画从小窗放大
    if (floatingSession.needRenderClip.clipWidth.getPx() !== floatW ||
      floatingSession.needRenderClip.clipHeight.getPx() !== floatH) {
      floatingSession.needRenderClip.setClipWidth(floatW);
      floatingSession.needRenderClip.setClipHeight(floatH);
      this.syncFloatWindowRect(floatingSession, curPosXPx, curPosYPx, floatW, floatH);
      this.updateSubSession(floatingSession);
    }

    floatingSession.floatingParam.isMinFloating = false;
    floatingSession.changeState(SCBSceneContainerState.FLOAT);
    this.setMiniFloatAppInteractionEnabled(floatingSession, true);
    this.markFloatExpandStart(floatingSession);

    animateTo({
      duration: MINI_FLOAT_ANIM_DURATION,
      curve: curves.springMotion(StartAndExitUtil.getResponse(StartAndExitResponse.NORMAL_START), 1.157, 0),
      onFinish: () => {
        this.syncFloatWindowRect(floatingSession, centerPosPx.posXPx, centerPosPx.posYPx, floatW, floatH);
        floatingSession.requestActivation(true);
        this.updateSubSession(floatingSession);
        this.syncFullFloatVisualForNormalize(floatingSession);
        this.markFloatExpandEnd(floatingSession);
      }
    }, () => {
      floatingSession.updateScaleForFloat(1, false);
      floatingSession.needRenderPos.setPosX(centerPos.posX);
      floatingSession.needRenderPos.setPosY(centerPos.posY);
    });
  }

  public startFloatWithAnimator(floatingSession: SCBSceneContainerSession) {
    const screenProperty = floatingSession.screenProperty;
    SCBScenePanelManager.getInstance(screenProperty)
      .getBackgroundBlurSession()
      .setBgBlurScale(0, 'enterFloatView');
    SCBScenePanelManager.getInstance(screenProperty).raiseSceneToTop(floatingSession);
    floatingSession.requestActivation(true);
    SceneBoardStateManager.getInstance().consumeEvent(CoreEventType.OPEN_APP);
    const baseW = screenProperty.width * FloatingScenePortraitStyle.DEFAULT_WIDTH_RATIO;
    const baseH = screenProperty.width < screenProperty.height ? baseW / FloatingScenePortraitStyle.ASPECT_RATIO :
      baseW * FloatingScenePortraitStyle.ASPECT_RATIO;
    const startPosX = px2vp((screenProperty.width - baseW) / 2);
    const startPosY = px2vp((screenProperty.height - baseH) / 2);
    floatingSession.needRenderClip.setClipWidth(baseW);
    floatingSession.needRenderClip.setClipHeight(baseH);
    floatingSession.needRenderPos.setPosX(startPosX);
    floatingSession.needRenderPos.setPosY(startPosY);
    floatingSession.needRenderAlpha.setNeedRenderAlpha(0);
    floatingSession.needRenderScale.setScaleX(0.1);
    floatingSession.needRenderScale.setScaleY(0.1);
    floatingSession.primarySession?.currRect.setPosNum(startPosX, startPosY);
    floatingSession.primarySession?.currRect.setSizeNum(baseW, baseH);
    this.updateSubSession(floatingSession);

    animateTo({
      duration: 400,
      curve: curves.springMotion(StartAndExitUtil.getResponse(StartAndExitResponse.NORMAL_START), 1.157, 0),
      onFinish: () => {
        floatingSession.needRenderScale.centerY = '0%';
        floatingSession.needRenderScale.centerX = '0%';
        floatingSession.requestActivation(true);
        SCBKeyboardManager.getInstance().notifyKeyboardAboveFloatContainerStateChange(false);
      }
    }, () => {
      floatingSession.needRenderAlpha.setNeedRenderAlpha(1);
      floatingSession.needRenderScale.setScaleX(1);
      floatingSession.needRenderScale.setScaleY(1);
    });
  }

  /** 拖动松手：若 ≥1/2 窗口在屏外则缩入左/右边栏 */
  public tryDockToEdgeOnRelease(floatingSession: SCBSceneContainerSession): boolean {
    if (floatingSession.floatingParam.isClosingFloat || floatingSession.floatingParam.isMinimized ||
      floatingSession.floatingParam.isInFullHotspot) {
      return false;
    }
    const dockSide = this.detectEdgeDockSide(floatingSession);
    if (dockSide === FloatEdgeDockSide.NONE) {
      return false;
    }
    this.dockToEdgeWithAnimation(floatingSession, dockSide);
    return true;
  }

  /** 缩入边栏：完整悬浮窗 / 默认小窗均可 */
  public dockFloatToEdgeBar(floatingSession: SCBSceneContainerSession,
    dockSide?: FloatEdgeDockSide): void {
    if (floatingSession.floatingParam.isClosingFloat || floatingSession.floatingParam.isMinimized ||
      floatingSession.floatingParam.isEdgeBarRestoring) {
      return;
    }
    floatingSession.floatingParam.isInFullHotspot = false;
    floatingSession.floatingParam.isFloatDragging = false;
    const side = dockSide ?? this.pickDockSideForMinimize(floatingSession);
    this.dockToEdgeWithAnimation(floatingSession, side);
  }

  /** 标题栏最小化：仅完整悬浮窗，固定缩入右边栏 */
  public minimizeFloatToEdgeBar(floatingSession: SCBSceneContainerSession): void {
    if (floatingSession.floatingParam.isMinFloating) {
      return;
    }
    this.dockFloatToEdgeBar(floatingSession);
  }

  /** 上滑回桌面 / 标题栏最小化：固定缩入右边栏（与默认小窗落位一致） */
  private pickDockSideForMinimize(_floatingSession: SCBSceneContainerSession): FloatEdgeDockSide {
    return FloatEdgeDockSide.RIGHT;
  }

  /** 是否已是默认位置的一步小窗（非贴边） */
  public isDefaultMiniFloatState(floatingSession: SCBSceneContainerSession): boolean {
    if (!floatingSession.isFloat || floatingSession.floatingParam.isMinimized ||
      !floatingSession.floatingParam.isMinFloating) {
      return false;
    }
    const defaultLayout = this.calcMiniFloatSizeAndPos(floatingSession.screenProperty);
    const targetPos = this.calcMiniVisualClipPosVp(defaultLayout);
    const tolerance = MultiWindowConstants.FLOAT_MINI_DEFAULT_POS_TOLERANCE_VP;
    return Math.abs(floatingSession.needRenderPos.posX - targetPos.posX) <= tolerance &&
      Math.abs(floatingSession.needRenderPos.posY - targetPos.posY) <= tolerance;
  }

  private static readonly FLOAT_RECENT_CARD_BG_OPACITY: number = 0.5;

  /** 进多任务前：全屏卡片壳 + 白半透明底 + 居中保持比例 */
  public prepareFloatForRecentCard(floatingSession: SCBSceneContainerSession): void {
    if (floatingSession.floatingParam.isMinimized) {
      return;
    }
    this.clearMiniFloatEntering(floatingSession);
    if (!this.floatRecentLayoutSnapshotMap.has(floatingSession.containerId)) {
      this.floatRecentLayoutSnapshotMap.set(floatingSession.containerId,
        new FloatRecentLayoutSnapshot(floatingSession));
    }
    this.setMiniFloatAppInteractionEnabled(floatingSession, false);
    floatingSession.floatingParam.isInFullHotspot = false;
    floatingSession.floatingParam.isFloatDragging = false;
    floatingSession.floatingParam.isFloatEdgeDrag = false;
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);
    const screenProperty = floatingSession.screenProperty;
    const floatClipSize = this.calcFloatClipSizePx(screenProperty);
    const floatW = floatClipSize.floatW;
    const floatH = floatClipSize.floatH;
    const fillScale = Math.min(screenProperty.width / floatW, screenProperty.height / floatH);
    const localCenterX = (screenProperty.width - floatW) / 2;
    const localCenterY = (screenProperty.height - floatH) / 2;
    const innerBorderRadius = FloatingSceneCommonStyle.CORNER_RADIUS * fillScale;

    floatingSession.floatingParam.needFloatScale = false;
    floatingSession.needRenderScale.setScaleX(1);
    floatingSession.needRenderScale.setScaleY(1);
    floatingSession.needRenderScale.centerX = '0%';
    floatingSession.needRenderScale.centerY = '0%';
    floatingSession.needRenderClip.setClipWidth(screenProperty.width);
    floatingSession.needRenderClip.setClipHeight(screenProperty.height);

    floatingSession.dividerParam.primary.useBlurStandIn = true;
    floatingSession.dividerParam.primary.blurStandInColor = '#ffffffff';
    floatingSession.dividerParam.primary.blurScale = SCBFloatManager.FLOAT_RECENT_CARD_BG_OPACITY;
    floatingSession.dividerParam.primary.opacity = 1;
    floatingSession.dividerParam.primary.sessionOpacity = 1;
    floatingSession.dividerParam.primary.posX = '0';
    floatingSession.dividerParam.primary.posY = '0';
    floatingSession.dividerParam.primary.width = `${px2vp(floatW)}`;
    floatingSession.dividerParam.primary.height = `${px2vp(floatH)}`;
    floatingSession.dividerParam.primary.sessionScaleX = fillScale;
    floatingSession.dividerParam.primary.sessionScaleY = fillScale;
    floatingSession.dividerParam.primary.sessionScaleCenterX = '50%';
    floatingSession.dividerParam.primary.sessionScaleCenterY = '50%';
    floatingSession.dividerParam.primary.scaleX = 1;
    floatingSession.dividerParam.primary.scaleY = 1;
    floatingSession.dividerParam.primary.setBorderRadius({
      topLeft: innerBorderRadius,
      topRight: innerBorderRadius,
      bottomLeft: innerBorderRadius,
      bottomRight: innerBorderRadius
    }, 'prepareFloatForRecentCard');
    floatingSession.floatingParam.cornerRadius = innerBorderRadius;

    this.syncFloatWindowRect(floatingSession, localCenterX, localCenterY, floatW, floatH);
    floatingSession.updateScaleForFloat(fillScale, false);
    this.updateSubSession(floatingSession);
  }

  /** 退出多任务：恢复 primary 默认布局并关闭卡片底 */
  public clearFloatRecentCardLayout(floatingSession: SCBSceneContainerSession,
    discardSnapshot: boolean = false): void {
    floatingSession.dividerParam.primary.posX = '0%';
    floatingSession.dividerParam.primary.posY = '0%';
    floatingSession.dividerParam.primary.width = '100%';
    floatingSession.dividerParam.primary.height = '100%';
    floatingSession.dividerParam.primary.sessionScaleX = 1;
    floatingSession.dividerParam.primary.sessionScaleY = 1;
    floatingSession.dividerParam.primary.sessionScaleCenterX = '0%';
    floatingSession.dividerParam.primary.sessionScaleCenterY = '0%';
    floatingSession.dividerParam.primary.useBlurStandIn = false;
    floatingSession.dividerParam.primary.blurScale = 0;
    floatingSession.dividerParam.primary.scaleX = 1;
    floatingSession.dividerParam.primary.scaleY = 1;
    if (discardSnapshot) {
      this.floatRecentLayoutSnapshotMap.delete(floatingSession.containerId);
      this.nextFloatRecentTransitionToken(floatingSession.containerId);
    }
  }

  private calcRecentVisualSnapshot(floatingSession: SCBSceneContainerSession,
    scrollOffsetX: number): FloatRecentLayoutSnapshot {
    const snapshot = new FloatRecentLayoutSnapshot(floatingSession);
    snapshot.visualX -= scrollOffsetX;
    return snapshot;
  }

  /** 卡片壳已完成最终布局后，以 FLIP 方式从原浮窗视觉位置连续移动到多任务位置 */
  public animateFloatIntoRecent(floatingSession: SCBSceneContainerSession, scrollOffsetX: number): void {
    const source = this.floatRecentLayoutSnapshotMap.get(floatingSession.containerId);
    if (source === undefined) {
      return;
    }
    const target = this.calcRecentVisualSnapshot(floatingSession, scrollOffsetX);
    const screenWVp = floatingSession.needRenderClip.clipWidth.getVp();
    const screenHVp = floatingSession.needRenderClip.clipHeight.getVp();
    if (screenWVp <= 0 || screenHVp <= 0) {
      return;
    }
    const targetScaleX = target.visualW / screenWVp;
    const targetScaleY = target.visualH / screenHVp;
    const startScaleX = source.visualW / screenWVp;
    const startScaleY = source.visualH / screenHVp;
    const token = this.nextFloatRecentTransitionToken(floatingSession.containerId);

    floatingSession.needRenderVisibility.setVisibilityWithDfx(true, TAG, 'animateFloatIntoRecent');
    floatingSession.needRenderScale.centerX = '0%';
    floatingSession.needRenderScale.centerY = '0%';
    floatingSession.needRenderPos.setPosX(source.visualX + scrollOffsetX);
    floatingSession.needRenderPos.setPosY(source.visualY);
    floatingSession.needRenderScale.setScaleX(startScaleX);
    floatingSession.needRenderScale.setScaleY(startScaleY);
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);
    floatingSession.needRenderAlpha.setNeedRenderAlpha(source.sceneAlpha);
    floatingSession.dividerParam.primary.blurScale = 0;

    animateTo({
      duration: MultiWindowConstants.FLOAT_RECENT_TRANSITION_DURATION,
      curve: Curve.FastOutSlowIn,
      onFinish: () => {
        if (!this.isCurrentFloatRecentTransition(floatingSession.containerId, token) ||
          !floatingSession.needRenderShowInRecent.showInRecent) {
          return;
        }
        floatingSession.needRenderPos.setPosX(target.posX);
        floatingSession.needRenderPos.setPosY(target.posY);
        floatingSession.needRenderScale.setScaleX(target.renderScaleX);
        floatingSession.needRenderScale.setScaleY(target.renderScaleY);
        floatingSession.needRenderScale.centerX = target.scaleCenterX;
        floatingSession.needRenderScale.centerY = target.scaleCenterY;
        floatingSession.needRenderTranslate.setTranslateX(target.translateX);
        floatingSession.needRenderTranslate.setTranslateY(target.translateY);
        floatingSession.floatingParam.needRenderTranslate.setTranslateX(target.floatTranslateX);
        floatingSession.floatingParam.needRenderTranslate.setTranslateY(target.floatTranslateY);
      }
    }, () => {
      floatingSession.needRenderPos.setPosX(target.visualX + scrollOffsetX);
      floatingSession.needRenderPos.setPosY(target.visualY);
      floatingSession.needRenderScale.setScaleX(targetScaleX);
      floatingSession.needRenderScale.setScaleY(targetScaleY);
      floatingSession.needRenderAlpha.setNeedRenderAlpha(1);
      floatingSession.dividerParam.primary.blurScale = SCBFloatManager.FLOAT_RECENT_CARD_BG_OPACITY;
    });
  }

  /** Recent 删除补位后直接采用新卡片布局，不重复播放从原浮窗位置进入的动画 */
  public settleFloatRecentLayout(floatingSession: SCBSceneContainerSession): void {
    this.nextFloatRecentTransitionToken(floatingSession.containerId);
    floatingSession.needRenderVisibility.setVisibilityWithDfx(true, TAG, 'settleFloatRecentLayout');
    floatingSession.needRenderAlpha.setNeedRenderAlpha(1);
    floatingSession.dividerParam.primary.blurScale = SCBFloatManager.FLOAT_RECENT_CARD_BG_OPACITY;
  }

  private applyFloatRecentSnapshot(floatingSession: SCBSceneContainerSession,
    snapshot: FloatRecentLayoutSnapshot): void {
    floatingSession.floatingParam.isMinFloating = snapshot.isMinFloating;
    floatingSession.floatingParam.needFloatScale = snapshot.needFloatScale;
    floatingSession.floatingParam.isShowTitleBar = snapshot.isShowTitleBar;
    floatingSession.changeState(snapshot.containerState);
    floatingSession.needRenderClip.setClipWidth(snapshot.clipWPx);
    floatingSession.needRenderClip.setClipHeight(snapshot.clipHPx);
    floatingSession.needRenderPos.setPosX(snapshot.posX);
    floatingSession.needRenderPos.setPosY(snapshot.posY);
    floatingSession.needRenderScale.setScaleX(snapshot.renderScaleX);
    floatingSession.needRenderScale.setScaleY(snapshot.renderScaleY);
    floatingSession.needRenderScale.centerX = snapshot.scaleCenterX;
    floatingSession.needRenderScale.centerY = snapshot.scaleCenterY;
    floatingSession.needRenderTranslate.setTranslateX(snapshot.translateX);
    floatingSession.needRenderTranslate.setTranslateY(snapshot.translateY);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(snapshot.floatTranslateX);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(snapshot.floatTranslateY);
    floatingSession.needRenderAlpha.setNeedRenderAlpha(snapshot.sceneAlpha);
    floatingSession.needRenderBorderRadius.setBorderRadius(snapshot.borderRadius);
    floatingSession.floatingParam.cornerRadius = snapshot.borderRadius;
    floatingSession.updateScaleForFloat(snapshot.contentScale, false);
  }

  private finishFloatRecentRestore(floatingSession: SCBSceneContainerSession,
    snapshot: FloatRecentLayoutSnapshot): void {
    this.applyFloatRecentSnapshot(floatingSession, snapshot);
    this.clearFloatRecentCardLayout(floatingSession);
    floatingSession.needRenderShowInRecent.setShowInRecentWithDfx(false, TAG, 'finishFloatRecentRestore');
    floatingSession.needRenderShowRecentTitle.setShowRecentTitle(false);
    floatingSession.needRenderTitleViewAlpha.setTitleViewAlpha(0);
    floatingSession.needRenderVisibility.setVisibilityWithDfx(true, TAG, 'finishFloatRecentRestore');
    this.syncFloatWindowRect(floatingSession, vp2px(snapshot.posX), vp2px(snapshot.posY),
      snapshot.clipWPx, snapshot.clipHPx);
    this.setMiniFloatAppInteractionEnabled(floatingSession, !snapshot.isMinFloating);
    this.updateSubSession(floatingSession);
    this.floatRecentLayoutSnapshotMap.delete(floatingSession.containerId);
  }

  /** 从多任务卡片连续移动回进入前的浮窗/小窗布局 */
  public animateFloatOutOfRecent(floatingSession: SCBSceneContainerSession, scrollOffsetX: number): boolean {
    const target = this.floatRecentLayoutSnapshotMap.get(floatingSession.containerId);
    if (target === undefined) {
      return false;
    }
    const source = this.calcRecentVisualSnapshot(floatingSession, scrollOffsetX);
    const targetClipWVp = px2vp(target.clipWPx);
    const targetClipHVp = px2vp(target.clipHPx);
    const targetContentScale = target.needFloatScale && target.contentScale > 0 ? target.contentScale : 1;
    if (targetClipWVp <= 0 || targetClipHVp <= 0 || targetContentScale <= 0) {
      this.finishFloatRecentRestore(floatingSession, target);
      return true;
    }
    const startScaleX = source.visualW / (targetClipWVp * targetContentScale);
    const startScaleY = source.visualH / (targetClipHVp * targetContentScale);
    const targetScaleX = target.visualW / (targetClipWVp * targetContentScale);
    const targetScaleY = target.visualH / (targetClipHVp * targetContentScale);
    const token = this.nextFloatRecentTransitionToken(floatingSession.containerId);

    this.clearFloatRecentCardLayout(floatingSession);
    // Panel 会立即切到 HOME，需同步交还输入给 SCBScalingScene，避免 RecentEventView 下树后留下无触摸层。
    floatingSession.needRenderShowInRecent.setShowInRecentWithDfx(false, TAG, 'animateFloatOutOfRecent');
    floatingSession.needRenderShowRecentTitle.setShowRecentTitle(false);
    floatingSession.floatingParam.isMinFloating = target.isMinFloating;
    floatingSession.floatingParam.needFloatScale = target.needFloatScale;
    floatingSession.floatingParam.isShowTitleBar = false;
    floatingSession.changeState(target.containerState);
    floatingSession.needRenderClip.setClipWidth(target.clipWPx);
    floatingSession.needRenderClip.setClipHeight(target.clipHPx);
    floatingSession.updateScaleForFloat(target.contentScale, false);
    floatingSession.needRenderScale.centerX = '0%';
    floatingSession.needRenderScale.centerY = '0%';
    floatingSession.needRenderPos.setPosX(source.visualX + scrollOffsetX);
    floatingSession.needRenderPos.setPosY(source.visualY);
    floatingSession.needRenderScale.setScaleX(startScaleX);
    floatingSession.needRenderScale.setScaleY(startScaleY);
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);
    floatingSession.needRenderAlpha.setNeedRenderAlpha(1);
    floatingSession.needRenderBorderRadius.setBorderRadius(target.borderRadius);
    floatingSession.floatingParam.cornerRadius = target.borderRadius;

    animateTo({
      duration: MultiWindowConstants.FLOAT_RECENT_TRANSITION_DURATION,
      curve: Curve.FastOutSlowIn,
      onFinish: () => {
        if (!this.isCurrentFloatRecentTransition(floatingSession.containerId, token)) {
          return;
        }
        this.finishFloatRecentRestore(floatingSession, target);
      }
    }, () => {
      floatingSession.needRenderPos.setPosX(target.visualX + scrollOffsetX);
      floatingSession.needRenderPos.setPosY(target.visualY);
      floatingSession.needRenderScale.setScaleX(targetScaleX);
      floatingSession.needRenderScale.setScaleY(targetScaleY);
      floatingSession.needRenderAlpha.setNeedRenderAlpha(target.sceneAlpha);
    });
    return true;
  }

  private shouldApplyNormalizeOnFinish(floatingSession: SCBSceneContainerSession): boolean {
    return !floatingSession.needRenderShowInRecent.showInRecent;
  }

  /** 动画回到默认位置小窗；已是默认小窗时立即 onFinish */
  public animateToDefaultMiniFloat(floatingSession: SCBSceneContainerSession, onFinish?: () => void): void {
    if (floatingSession.floatingParam.isMinimized) {
      onFinish?.();
      return;
    }
    if (this.isDefaultMiniFloatState(floatingSession)) {
      onFinish?.();
      return;
    }

    const screenProperty = floatingSession.screenProperty;
    const floatClipSize = this.calcFloatClipSizePx(screenProperty);
    const floatW = floatClipSize.floatW;
    const floatH = floatClipSize.floatH;
    const miniVisual = this.calcMiniFloatSizeAndPos(screenProperty);
    const targetClipPos = this.calcMiniVisualClipPosVp(miniVisual);
    const targetClipPosPx = this.calcMiniVisualClipPosPx(miniVisual);
    const miniScale = this.calcMiniContentScale();
    const curPosXPx = vp2px(floatingSession.needRenderPos.posX);
    const curPosYPx = vp2px(floatingSession.needRenderPos.posY);

    if (floatingSession.needRenderClip.clipWidth.getPx() !== floatW ||
      floatingSession.needRenderClip.clipHeight.getPx() !== floatH) {
      this.alignFloatClipIfMismatch(floatingSession, floatW, floatH, curPosXPx, curPosYPx);
    }

    floatingSession.floatingParam.isInFullHotspot = false;
    floatingSession.floatingParam.isFloatDragging = false;
    floatingSession.floatingParam.isFloatEdgeDrag = false;
    floatingSession.floatingParam.isEdgeBarRestoring = false;
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);

    if (!floatingSession.floatingParam.isMinFloating) {
      this.syncFullFloatVisualForNormalize(floatingSession);
    }

    if (floatingSession.floatingParam.isMinFloating) {
      animateTo({
        duration: MINI_FLOAT_ANIM_DURATION,
        curve: curves.springMotion(StartAndExitUtil.getResponse(StartAndExitResponse.NORMAL_START), 1.157, 0),
        onFinish: () => {
          if (this.shouldApplyNormalizeOnFinish(floatingSession)) {
            this.syncMiniFloatPosition(floatingSession);
          }
          onFinish?.();
        }
      }, () => {
        if (this.shouldApplyNormalizeOnFinish(floatingSession)) {
          floatingSession.needRenderPos.setPosX(targetClipPos.posX);
          floatingSession.needRenderPos.setPosY(targetClipPos.posY);
        }
      });
      return;
    }

    floatingSession.floatingParam.isMinFloating = true;
    floatingSession.changeState(SCBSceneContainerState.MINI_FLOAT);
    floatingSession.floatingParam.needFloatScale = true;
    this.setMiniFloatAppInteractionEnabled(floatingSession, false);

    animateTo({
      duration: MINI_FLOAT_ANIM_DURATION,
      curve: curves.springMotion(StartAndExitUtil.getResponse(StartAndExitResponse.NORMAL_START), 1.157, 0),
      onFinish: () => {
        if (this.shouldApplyNormalizeOnFinish(floatingSession)) {
          floatingSession.needRenderScale.setScaleX(1);
          floatingSession.needRenderScale.setScaleY(1);
          floatingSession.needRenderScale.centerX = '0%';
          floatingSession.needRenderScale.centerY = '0%';
          floatingSession.updateScaleForFloat(miniScale, false);
          this.syncFloatWindowRect(floatingSession, targetClipPosPx.posXPx, targetClipPosPx.posYPx, floatW, floatH);
          floatingSession.requestActivation(true);
          this.updateSubSession(floatingSession);
        }
        onFinish?.();
      }
    }, () => {
      if (this.shouldApplyNormalizeOnFinish(floatingSession)) {
        floatingSession.updateScaleForFloat(miniScale, false);
        floatingSession.needRenderPos.setPosX(targetClipPos.posX);
        floatingSession.needRenderPos.setPosY(targetClipPos.posY);
      }
    });
  }

  /** 是否需归位：完整悬浮窗，或小窗但不在默认落位 */
  public needsNormalizeToDefaultMiniFloat(floatingSession: SCBSceneContainerSession): boolean {
    if (floatingSession.floatingParam.isMinimized) {
      return false;
    }
    if (!floatingSession.floatingParam.isMinFloating) {
      return true;
    }
    return !this.isDefaultMiniFloatState(floatingSession);
  }

  /**
   * 上滑回桌面：非默认小窗时动画归位至默认落位。
   * @returns true 表示已触发归位动画
   */
  public normalizeToDefaultMiniFloatOnSwipeUp(floatingSession: SCBSceneContainerSession): boolean {
    if (this.isFloatExpandInProgress(floatingSession)) {
      return false;
    }
    if (!this.needsNormalizeToDefaultMiniFloat(floatingSession)) {
      return false;
    }
    this.animateToDefaultMiniFloat(floatingSession);
    return true;
  }

  /** 回桌面松手：已是默认小窗则贴边 */
  public tryDockDefaultMiniFloatOnReturnHome(floatingSession: SCBSceneContainerSession): boolean {
    if (floatingSession.floatingParam.isMinimized || !this.isDefaultMiniFloatState(floatingSession)) {
      return false;
    }
    this.dockFloatToEdgeBar(floatingSession);
    return true;
  }

  /** 点击边栏：从边栏位置一次动画恢复到小窗/悬浮窗默认落位 */
  public restoreFromEdgeBar(floatingSession: SCBSceneContainerSession): void {
    if (!floatingSession.floatingParam.isMinimized) {
      return;
    }
    const dockSide = floatingSession.floatingParam.edgeDockSide !== FloatEdgeDockSide.NONE ?
      floatingSession.floatingParam.edgeDockSide as FloatEdgeDockSide :
      FloatEdgeDockSide.LEFT;
    const defaultLayout = this.calcDefaultFloatLayout(floatingSession);
    const cachedLayout = this.edgeDockLayoutCacheMap.get(floatingSession.containerId);
    if (cachedLayout !== undefined) {
      defaultLayout.borderRadius = cachedLayout.borderRadius;
    }
    this.restoreFromEdgeWithAnimation(floatingSession, dockSide, defaultLayout);
  }

  /** 系统 overlay 按 containerId 恢复 */
  public restoreFromEdgeBarByContainerId(containerId: number, screenProperty: SCBScreenProperty): void {
    const list = SCBScenePanelManager.getInstance(screenProperty).getFloatingSessionList();
    for (let i = 0; i < list.length; i++) {
      const session = list[i];
      if (session && session.containerId === containerId) {
        this.restoreFromEdgeBar(session);
        return;
      }
    }
  }

  /** 拖动过程中预览 Y，同步 WMS 热区避免跟手错位 */
  public previewEdgeBarPosY(containerId: number, posY: number, screenProperty: SCBScreenProperty): void {
    const clampedY = FloatEdgeBarLayoutUtil.clampBarPosY(posY, screenProperty, this.getStatusBarHeightVp());
    const bars = this.getEdgeBarScreenState(screenProperty.screenId).bars;
    for (let i = 0; i < bars.length; i++) {
      if (bars[i].containerId === containerId) {
        bars[i].posY = clampedY;
        break;
      }
    }
    this.updateFloatEdgeBarResponseRegion(screenProperty);
  }

  /** 边栏垂直拖动松手：提交 Y 并同步浮窗 WMS 位置 */
  public moveEdgeBarByContainerId(containerId: number, posY: number, screenProperty: SCBScreenProperty): void {
    const list = SCBScenePanelManager.getInstance(screenProperty).getFloatingSessionList();
    for (let i = 0; i < list.length; i++) {
      const session = list[i];
      if (session === undefined || session === null || session.containerId !== containerId ||
        !session.floatingParam.isMinimized) {
        continue;
      }
      const clampedY = FloatEdgeBarLayoutUtil.clampBarPosY(posY, screenProperty, this.getStatusBarHeightVp());
      session.floatingParam.edgeBarPosY = clampedY;
      session.needRenderPos.setPosY(clampedY);
      const posXPx = vp2px(session.needRenderPos.posX);
      const clipWPx = session.needRenderClip.clipWidth.getPx();
      const clipHPx = session.needRenderClip.clipHeight.getPx();
      this.syncFloatWindowRect(session, posXPx, vp2px(clampedY), clipWPx, clipHPx);
      this.syncEdgeBarOverlayBridge(screenProperty);
      return;
    }
  }

  private syncEdgeBarOverlayBridge(screenProperty: SCBScreenProperty): void {
    const screenId = screenProperty.screenId;
    const states: FloatEdgeBarTouchState[] = [];
    const list = SCBScenePanelManager.getInstance(screenProperty).getFloatingSessionList();
    for (let i = 0; i < list.length; i++) {
      const session = list[i];
      if (session !== undefined && session !== null && session.floatingParam.isMinimized) {
        states.push(new FloatEdgeBarTouchState(
          session.containerId,
          session.floatingParam.edgeDockSide,
          session.floatingParam.edgeBarPosY));
      }
    }
    const screenState = this.getEdgeBarScreenState(screenId);
    screenState.bars = states.slice();
    screenState.commit++;
    const tick = (AppStorage.get<number>(MultiWindowConstants.FLOAT_EDGE_BAR_REFRESH_KEY) ?? 0) + 1;
    AppStorage.setOrCreate(MultiWindowConstants.FLOAT_EDGE_BAR_REFRESH_KEY, tick);
    const hasBars = states.length > 0;
    this.ensureFloatEdgeBarSystemSessionReady(screenProperty, hasBars);
    this.updateFloatEdgeBarResponseRegion(screenProperty);
    this.notifyEdgeBarRefreshListeners(screenId);
  }

  /** 右缘小窗恢复：动画阶段保持 centerX=100%，posX 需按右锚点换算，避免 onFinish 切回 0% 时闪跳 */
  private calcEdgeRestoreAnimTargetPos(floatingSession: SCBSceneContainerSession,
    dockSide: FloatEdgeDockSide, targetLayout: FloatEdgeDockLayoutCache): FloatClipPosVp {
    let posX = targetLayout.posX;
    const posY = targetLayout.posY;
    if (targetLayout.isMinFloating && dockSide === FloatEdgeDockSide.RIGHT) {
      const clipWVp = floatingSession.needRenderClip.clipWidth.getVp();
      posX = targetLayout.posX - clipWVp * (1 - targetLayout.contentScale);
    }
    return new FloatClipPosVp(posX, posY);
  }

  private applyEdgeBarRestoreStartState(floatingSession: SCBSceneContainerSession,
    dockPosX: number, barY: number, dockLayout: FloatEdgeDockLayout,
    dockCenter: FloatEdgeDockLayout): void {
    floatingSession.needRenderPos.setPosX(dockPosX);
    floatingSession.needRenderPos.setPosY(barY);
    floatingSession.needRenderAlpha.setNeedRenderAlpha(1);
    floatingSession.needRenderScale.setScaleX(dockLayout.dockScaleX);
    floatingSession.needRenderScale.setScaleY(dockLayout.dockScaleY);
    floatingSession.needRenderScale.centerX = dockCenter.centerX;
    floatingSession.needRenderScale.centerY = dockCenter.centerY;
  }

  private applyEdgeBarRestoreBorderRadius(floatingSession: SCBSceneContainerSession, borderRadius: number): void {
    floatingSession.needRenderBorderRadius.setBorderRadius(borderRadius);
    floatingSession.floatingParam.cornerRadius = borderRadius;
  }

  private restoreFromEdgeWithAnimation(floatingSession: SCBSceneContainerSession,
    dockSide: FloatEdgeDockSide, targetLayout: FloatEdgeDockLayoutCache): void {
    const dockCenter = this.getDockScaleCenter(dockSide);

    this.alignFloatClipIfMismatch(floatingSession, targetLayout.clipWPx, targetLayout.clipHPx,
      vp2px(floatingSession.needRenderPos.posX), vp2px(floatingSession.needRenderPos.posY));
    const dockLayoutAligned = this.calcEdgeDockLayout(floatingSession, dockSide);
    const animTargetPos = this.calcEdgeRestoreAnimTargetPos(floatingSession, dockSide, targetLayout);

    this.applyEdgeBarRestoreStartState(floatingSession, dockLayoutAligned.posX, dockLayoutAligned.posY,
      dockLayoutAligned, dockCenter);
    floatingSession.floatingParam.isMinimized = false;
    floatingSession.floatingParam.edgeDockSide = FloatEdgeDockSide.NONE;
    floatingSession.floatingParam.isEdgeBarRestoring = true;
    this.syncUnclearableInRecentForEdgeDock(floatingSession);
    this.syncEdgeBarOverlayBridge(floatingSession.screenProperty);
    animateToImmediately({ duration: 0 }, () => {
      this.applyEdgeBarRestoreStartState(floatingSession, dockLayoutAligned.posX, dockLayoutAligned.posY,
        dockLayoutAligned, dockCenter);
    });

    const targetPosXPx = vp2px(targetLayout.posX);
    const targetPosYPx = vp2px(targetLayout.posY);
    const restoreDuration = MultiWindowConstants.FLOAT_EDGE_RESTORE_EXPAND_DURATION +
      MultiWindowConstants.FLOAT_EDGE_RESTORE_SLIDE_DURATION;

    animateTo({
      duration: restoreDuration,
      curve: Curve.FastOutSlowIn,
      onFinish: () => {
        floatingSession.floatingParam.edgeBarPosY = 0;
        floatingSession.floatingParam.isEdgeBarRestoring = false;
        floatingSession.needRenderPos.setPosX(targetLayout.posX);
        floatingSession.needRenderPos.setPosY(targetLayout.posY);
        floatingSession.needRenderScale.centerX = targetLayout.scaleCenterX;
        floatingSession.needRenderScale.centerY = targetLayout.scaleCenterY;
        floatingSession.needRenderClip.setClipWidth(targetLayout.clipWPx);
        floatingSession.needRenderClip.setClipHeight(targetLayout.clipHPx);
        this.applyEdgeBarRestoreBorderRadius(floatingSession, targetLayout.borderRadius);
        this.syncFloatWindowRect(floatingSession, targetPosXPx, targetPosYPx, targetLayout.clipWPx,
          targetLayout.clipHPx);
        this.setMiniFloatAppInteractionEnabled(floatingSession, !targetLayout.isMinFloating);
        this.updateSubSession(floatingSession);
        this.edgeDockLayoutCacheMap.delete(floatingSession.containerId);
      }
    }, () => {
      floatingSession.floatingParam.isMinFloating = targetLayout.isMinFloating;
      floatingSession.floatingParam.needFloatScale = targetLayout.needFloatScale;
      floatingSession.needRenderPos.setPosX(animTargetPos.posX);
      floatingSession.needRenderPos.setPosY(animTargetPos.posY);
      floatingSession.needRenderAlpha.setNeedRenderAlpha(targetLayout.sceneAlpha);
      this.applyEdgeBarRestoreBorderRadius(floatingSession, targetLayout.borderRadius);
      floatingSession.updateScaleForFloat(targetLayout.contentScale, false);
      floatingSession.needRenderScale.setScaleX(targetLayout.renderScaleX);
      floatingSession.needRenderScale.setScaleY(targetLayout.renderScaleY);
    });
  }

  private calcEdgeDockPosX(floatingSession: SCBSceneContainerSession, dockSide: FloatEdgeDockSide): number {
    const clipWVp = floatingSession.needRenderClip.clipWidth.getVp();
    const screenWVp = px2vp(floatingSession.screenProperty.width);
    if (dockSide === FloatEdgeDockSide.LEFT) {
      return 0;
    }
    return screenWVp - clipWVp;
  }

  private getDockScaleCenter(dockSide: FloatEdgeDockSide): FloatEdgeDockLayout {
    if (dockSide === FloatEdgeDockSide.LEFT) {
      return new FloatEdgeDockLayout(0, 0, 1, 1, '0%', '0%');
    }
    return new FloatEdgeDockLayout(0, 0, 1, 1, '100%', '0%');
  }

  private getContentScale(floatingSession: SCBSceneContainerSession): number {
    if (floatingSession.floatingParam.needFloatScale && floatingSession.floatingParam.scale > 0) {
      return floatingSession.floatingParam.scale;
    }
    return 1;
  }

  private getVisualWidthVp(floatingSession: SCBSceneContainerSession): number {
    const clipW = floatingSession.needRenderClip.clipWidth.getVp();
    return clipW * floatingSession.needRenderScale.scaleX * this.getContentScale(floatingSession);
  }

  private detectEdgeDockSide(floatingSession: SCBSceneContainerSession): FloatEdgeDockSide {
    const posX = floatingSession.needRenderPos.posX;
    const visualW = this.getVisualWidthVp(floatingSession);
    if (visualW <= 0) {
      return FloatEdgeDockSide.NONE;
    }
    const screenWVp = px2vp(floatingSession.screenProperty.width);
    const offLeft = Math.max(0, -posX);
    const offRight = Math.max(0, posX + visualW - screenWVp);
    const threshold = visualW * MultiWindowConstants.FLOAT_EDGE_DOCK_OFFSCREEN_RATIO;
    if (offLeft >= threshold) {
      return FloatEdgeDockSide.LEFT;
    }
    if (offRight >= threshold) {
      return FloatEdgeDockSide.RIGHT;
    }
    return FloatEdgeDockSide.NONE;
  }

  /** 贴边瞬间快照：本次拖动松手、尚未缩入边栏前的 pos/scale 等 */
  private cacheLayoutBeforeDock(floatingSession: SCBSceneContainerSession, dockSide: FloatEdgeDockSide): void {
    const cache = new FloatEdgeDockLayoutCache(
      floatingSession.needRenderPos.posX,
      floatingSession.needRenderPos.posY,
      floatingSession.needRenderClip.clipWidth.getPx(),
      floatingSession.needRenderClip.clipHeight.getPx(),
      floatingSession.floatingParam.isMinFloating,
      floatingSession.floatingParam.needFloatScale,
      floatingSession.floatingParam.scale,
      floatingSession.needRenderAlpha.sceneAlpha,
      floatingSession.floatingParam.cornerRadius,
      floatingSession.needRenderScale.scaleX,
      floatingSession.needRenderScale.scaleY,
      floatingSession.needRenderScale.centerX as string,
      floatingSession.needRenderScale.centerY as string,
      dockSide);
    this.edgeDockLayoutCacheMap.set(floatingSession.containerId, cache);
  }

  private calcDefaultFloatLayout(floatingSession: SCBSceneContainerSession): FloatEdgeDockLayoutCache {
    const screenProperty = floatingSession.screenProperty;
    if (floatingSession.floatingParam.isMinFloating) {
      const miniVisual = this.calcMiniFloatSizeAndPos(screenProperty);
      const floatClip = this.calcFloatClipSizePx(screenProperty);
      return new FloatEdgeDockLayoutCache(
        miniVisual.posX, miniVisual.posY, floatClip.floatW, floatClip.floatH,
        true, true, this.calcMiniContentScale(), 1, this.calcMiniFloatBorderRadiusVp());
    }
    const floatClip = this.calcFloatClipSizePx(screenProperty);
    const centerPos = this.calcFloatCenterPosVp(screenProperty, floatClip.floatW, floatClip.floatH);
    return new FloatEdgeDockLayoutCache(
      centerPos.posX, centerPos.posY, floatClip.floatW, floatClip.floatH,
      false, false, 1, 1, FloatingSceneCommonStyle.CORNER_RADIUS);
  }

  private calcEdgeBarPosY(floatingSession: SCBSceneContainerSession): number {
    const statusBarH = this.getStatusBarHeightVp();
    let posY = floatingSession.floatingParam.edgeBarPosY;
    if (posY <= 0) {
      posY = floatingSession.needRenderPos.posY;
    }
    if (posY <= 0) {
      posY = MultiWindowConstants.FLOAT_EDGE_BAR_DEFAULT_Y_VP;
    }
    return FloatEdgeBarLayoutUtil.clampBarPosY(posY, floatingSession.screenProperty, statusBarH);
  }

  /** 旋转后按新屏宽/clip 重算贴边 dock 几何（仍保持 isMinimized） */
  private refreshMinimizedFloatLayoutForScreen(floatingSession: SCBSceneContainerSession,
    screenProperty: SCBScreenProperty): void {
    floatingSession.screenProperty.copy(screenProperty);
    const dockSide = floatingSession.floatingParam.edgeDockSide as FloatEdgeDockSide;
    if (dockSide === FloatEdgeDockSide.NONE) {
      return;
    }
    const floatClip = this.calcFloatClipSizePx(screenProperty);
    this.alignFloatClipIfMismatch(floatingSession, floatClip.floatW, floatClip.floatH,
      vp2px(floatingSession.needRenderPos.posX), vp2px(floatingSession.needRenderPos.posY));
    const dockLayout = this.calcEdgeDockLayout(floatingSession, dockSide);
    const dockCenter = this.getDockScaleCenter(dockSide);
    floatingSession.floatingParam.edgeBarPosY = dockLayout.posY;
    floatingSession.needRenderPos.setPosX(dockLayout.posX);
    floatingSession.needRenderPos.setPosY(dockLayout.posY);
    floatingSession.needRenderScale.setScaleX(dockLayout.dockScaleX);
    floatingSession.needRenderScale.setScaleY(dockLayout.dockScaleY);
    floatingSession.needRenderScale.centerX = dockCenter.centerX;
    floatingSession.needRenderScale.centerY = dockCenter.centerY;
    this.syncFloatWindowRect(floatingSession, vp2px(dockLayout.posX), vp2px(dockLayout.posY),
      floatClip.floatW, floatClip.floatH);
  }

  private calcEdgeDockLayout(floatingSession: SCBSceneContainerSession,
    dockSide: FloatEdgeDockSide): FloatEdgeDockLayout {
    const clipWVp = floatingSession.needRenderClip.clipWidth.getVp();
    const clipHVp = floatingSession.needRenderClip.clipHeight.getVp();
    const contentScale = this.getContentScale(floatingSession);
    const barWVp = MultiWindowConstants.FLOAT_EDGE_BAR_WIDTH_VP;
    const barHVp = MultiWindowConstants.FLOAT_EDGE_BAR_HEIGHT_VP;
    const screenWVp = px2vp(floatingSession.screenProperty.width);
    const posY = this.calcEdgeBarPosY(floatingSession);
    const dockScaleX = barWVp / (clipWVp * contentScale);
    const dockScaleY = barHVp / (clipHVp * contentScale);
    if (dockSide === FloatEdgeDockSide.LEFT) {
      return new FloatEdgeDockLayout(0, posY, dockScaleX, dockScaleY, '0%', '0%');
    }
    return new FloatEdgeDockLayout(screenWVp - clipWVp, posY, dockScaleX, dockScaleY, '100%', '0%');
  }

  private dockToEdgeWithAnimation(floatingSession: SCBSceneContainerSession, dockSide: FloatEdgeDockSide): void {
    if (floatingSession.floatingParam.isClosingFloat) {
      floatLog.showInfo(`dockToEdgeWithAnimation ignored, float is closing: ${floatingSession.getName()}`);
      return;
    }
    this.clearMiniFloatEntering(floatingSession);
    this.cacheLayoutBeforeDock(floatingSession, dockSide);
    const clipWPx = floatingSession.needRenderClip.clipWidth.getPx();
    const clipHPx = floatingSession.needRenderClip.clipHeight.getPx();
    const dockLayout = this.calcEdgeDockLayout(floatingSession, dockSide);
    const posXPx = vp2px(dockLayout.posX);
    const posYPx = vp2px(dockLayout.posY);

    floatingSession.floatingParam.isFloatDragging = false;
    floatingSession.floatingParam.isInFullHotspot = false;
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);

    animateTo({
      duration: MultiWindowConstants.FLOAT_EDGE_DOCK_ANIM_DURATION,
      curve: Curve.Smooth,
      onFinish: () => {
        this.syncFloatWindowRect(floatingSession, posXPx, posYPx, clipWPx, clipHPx);
        this.setMiniFloatAppInteractionEnabled(floatingSession, false);
        this.updateSubSession(floatingSession);
        floatingSession.floatingParam.timestampEnterSideBar = Date.now();
        this.syncEdgeBarOverlayBridge(floatingSession.screenProperty);
      }
    }, () => {
      floatingSession.floatingParam.isMinimized = true;
      floatingSession.floatingParam.edgeDockSide = dockSide;
      floatingSession.floatingParam.edgeBarPosY = dockLayout.posY;
      floatingSession.needRenderScale.setScaleX(dockLayout.dockScaleX);
      floatingSession.needRenderScale.setScaleY(dockLayout.dockScaleY);
      floatingSession.needRenderScale.centerX = dockLayout.centerX;
      floatingSession.needRenderScale.centerY = dockLayout.centerY;
      floatingSession.needRenderPos.setPosX(dockLayout.posX);
      floatingSession.needRenderPos.setPosY(dockLayout.posY);
      floatingSession.needRenderAlpha.setNeedRenderAlpha(0);
      floatingSession.needRenderBorderRadius.setBorderRadius(MultiWindowConstants.FLOAT_EDGE_BAR_BORDER_RADIUS);
      floatingSession.floatingParam.cornerRadius = MultiWindowConstants.FLOAT_EDGE_BAR_BORDER_RADIUS;
      this.syncUnclearableInRecentForEdgeDock(floatingSession);
      this.syncEdgeBarOverlayBridge(floatingSession.screenProperty);
    });
  }

  public exitFloatWithAnimator(floatingSession: SCBSceneContainerSession) {
    if (floatingSession.floatingParam.isClosingFloat) {
      floatLog.showInfo(`exitFloatWithAnimator ignored, float is closing: ${floatingSession.getName()}`);
      return;
    }
    floatingSession.floatingParam.isClosingFloat = true;
    this.clearMiniFloatEntering(floatingSession);
    this.edgeDockLayoutCacheMap.delete(floatingSession.containerId);
    this.floatRecentLayoutSnapshotMap.delete(floatingSession.containerId);
    this.nextFloatRecentTransitionToken(floatingSession.containerId);
    if (floatingSession.floatingParam.isMinimized) {
      floatingSession.floatingParam.isMinimized = false;
      floatingSession.floatingParam.edgeDockSide = FloatEdgeDockSide.NONE;
      floatingSession.floatingParam.edgeBarPosY = 0;
      floatingSession.floatingParam.isEdgeBarRestoring = false;
      this.syncEdgeBarOverlayBridge(floatingSession.screenProperty);
    }
    this.syncUnclearableInRecentForEdgeDock(floatingSession);
    if (floatingSession.floatingParam.isMinFloating) {
      this.setMiniFloatAppInteractionEnabled(floatingSession, true);
    }
    const targetScale: number = 0;
    const contentScale = floatingSession.floatingParam.isMinFloating &&
      floatingSession.floatingParam.needFloatScale && floatingSession.floatingParam.scale > 0 ?
      floatingSession.floatingParam.scale : 1;
    const targetTranslateX: number =
      floatingSession.needRenderTranslate.translateX + floatingSession.needRenderClip.clipWidth.getVp() *
      contentScale * (floatingSession.needRenderScale.scaleX - targetScale) / 2;
    const targetTranslateY: number =
      floatingSession.needRenderTranslate.translateY + floatingSession.needRenderClip.clipHeight.getVp() *
      contentScale * (floatingSession.needRenderScale.scaleY - targetScale) / 2;

    // 执行动画
    animateTo({
      duration: 400,
      curve: Curve.FastOutSlowIn,
      onFinish: () => {
        let sceneSession = floatingSession.primarySession;
        if (sceneSession) {
          this.completeFloatToFullscreenBackground(floatingSession);
        } else {
          floatingSession.floatingParam.isClosingFloat = false;
        }
      }
    }, () => {
      floatingSession.needRenderTranslate.setTranslateX(targetTranslateX);
      floatingSession.needRenderTranslate.setTranslateY(targetTranslateY);
      floatingSession.needRenderScale.setScaleX(targetScale);
      floatingSession.needRenderScale.setScaleY(targetScale);
      floatingSession.needRenderAlpha.setNeedRenderAlpha(0);
    });
  }

  /**
   * Move a converted session from the floating list to the normal session
   * list. This only changes session attributes/list ownership; it does not
   * request foreground activation.
   */
  public completeFloatToFullscreenBackground(floatingSession: SCBSceneContainerSession,
    isDelegator?: boolean): void {
    if (!floatingSession?.primarySession) {
      return;
    }
    const panelManager = SCBScenePanelManager.getInstance(floatingSession.screenProperty);
    // A float can be converted while its recent-card FLIP snapshot is still
    // cached. Discard that float-only snapshot before the normal fullscreen
    // container is rendered again.
    this.clearFloatRecentCardLayout(floatingSession, true);
    // Reset the app session's WMS floating scale and dimensions together with
    // the window mode. Resetting only the container render scale leaves the
    // application surface at its old mini float size.
    floatingSession.primarySession.initFloatingSceneOnTransferSession(floatingSession.screenProperty);
    floatingSession.secondarySession?.initFloatingSceneOnTransferSession(floatingSession.screenProperty);
    floatingSession.primarySession.updateCurRectForMultiWindowToFull(floatingSession.screenProperty);
    floatingSession.secondarySession?.updateCurRectForMultiWindowToFull(floatingSession.screenProperty);
    floatingSession.isFloat = false;
    floatingSession.isFloatView = false;
    floatingSession.floatingParam.isClosingFloat = false;
    floatingSession.floatingParam.isMinFloating = false;
    floatingSession.floatingParam.isMinimized = false;
    floatingSession.floatingParam.edgeDockSide = FloatEdgeDockSide.NONE;
    floatingSession.floatingParam.edgeBarPosY = 0;
    floatingSession.floatingParam.isEdgeBarRestoring = false;
    floatingSession.floatingParam.needFloatScale = false;
    floatingSession.floatingParam.isInFullHotspot = false;
    floatingSession.floatingParam.isFloatDragging = false;
    floatingSession.floatingParam.isFloatEdgeDrag = false;
    floatingSession.floatingParam.isShowTitleBar = false;
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);
    this.syncUnclearableInRecentForEdgeDock(floatingSession);
    this.syncEdgeBarOverlayBridge(floatingSession.screenProperty);

    panelManager.removeFloatContainerSession(floatingSession);
    if (panelManager.getSceneContainerSessionList().findIndexByContainerId(floatingSession.containerId) < 0) {
      panelManager.addSceneContainerSession(floatingSession);
    }
    floatingSession.changeState(SCBSceneContainerState.FULL_SCREEN);
    floatingSession.initAll();
    floatingSession.floatingParam.snapshotWidthPx = floatingSession.screenProperty.width;
    floatingSession.floatingParam.snapshotHeightPx = floatingSession.screenProperty.height;
    // This flag also forces an inactive container to render on HOME. Clear it
    // after conversion; the next recent entry will set it again as a normal
    // fullscreen card.
    floatingSession.needRenderShowInRecent.setShowInRecentWithDfx(false, TAG,
      'completeFloatToFullscreenBackground');
    // Request background after the list and geometry have been converted so
    // no lifecycle callback can observe this session as a floating window.
    floatingSession.requestSceneBackground(isDelegator);
    SCBKeyboardManager.getInstance().notifyKeyboardAboveFloatContainerStateChange();
    floatLog.showInfo(`completeFloatToFullscreenBackground: ${floatingSession.getName()}`);
  }

  /** Whether a floating session is protected by the recent-task lock. */
  public isLockedInRecent(floatingSession: SCBSceneContainerSession): boolean {
    return !!floatingSession?.isAppLockedForbidDelete ||
      !!floatingSession?.primarySession?.sceneInfo?.isLockedInRecent ||
      !!floatingSession?.secondarySession?.sceneInfo?.isLockedInRecent;
  }

  /** Whether the session is still managed as a floating window. */
  public isFloatingSession(floatingSession: SCBSceneContainerSession): boolean {
    if (!floatingSession) {
      return false;
    }
    if (floatingSession.isFloat || floatingSession.isFloatView) {
      return true;
    }
    return SCBScenePanelManager.getInstance(floatingSession.screenProperty)
      .getFloatingSessionList().findIndexByContainerId(floatingSession.containerId) >= 0;
  }

  /**
   * 复用 session 进分屏等场景：清理浮窗侧状态与缓存，不销毁 session、无退出动画。
   */
  public detachFloatStateForReuse(floatingSession: SCBSceneContainerSession): void {
    this.clearMiniFloatEntering(floatingSession);
    this.edgeDockLayoutCacheMap.delete(floatingSession.containerId);
    this.clearFloatRecentCardLayout(floatingSession, true);
    if (floatingSession.floatingParam.isMinFloating) {
      floatingSession.floatingParam.isMinFloating = false;
      this.setMiniFloatAppInteractionEnabled(floatingSession, true);
    }
    if (floatingSession.floatingParam.isMinimized) {
      floatingSession.floatingParam.isMinimized = false;
      floatingSession.floatingParam.edgeDockSide = FloatEdgeDockSide.NONE;
      floatingSession.floatingParam.edgeBarPosY = 0;
      floatingSession.floatingParam.isEdgeBarRestoring = false;
      this.syncEdgeBarOverlayBridge(floatingSession.screenProperty);
    }
    floatingSession.floatingParam.needFloatScale = false;
    floatingSession.floatingParam.isInFullHotspot = false;
    floatingSession.floatingParam.isFloatDragging = false;
    floatingSession.floatingParam.isShowTitleBar = false;
    floatingSession.needRenderTranslate.setTranslateX(0);
    floatingSession.needRenderTranslate.setTranslateY(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateX(0);
    floatingSession.floatingParam.needRenderTranslate.setTranslateY(0);
    floatingSession.needRenderShowInRecent.setShowInRecentWithDfx(false, TAG, 'detachFloatStateForReuse');
    this.syncUnclearableInRecentForEdgeDock(floatingSession);
  }
}
