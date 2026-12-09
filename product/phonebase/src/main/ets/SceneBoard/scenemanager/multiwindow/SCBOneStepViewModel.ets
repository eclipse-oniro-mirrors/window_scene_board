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

import { launcherVisualEffectMgr } from '@ohos/launchercommon/Index';
import { LogDomain, LogHelper } from '@ohos/basicutils';
import { OneStepState, oneStepStateManagerInstance } from '@ohos/gesturenavigation/src/main/ets/constants/CommonConstants';
import {
  SCBGestureAction,
  SCBGestureActionId,
  SCBGestureActionOption,
  SCBSceneContainerSession,
  SCBScreenProperty,
  ScenePanelState
} from '@ohos/windowscene';
import { OneStepStateVm } from '../floatingball/vm/OneStepStateVm';
import { SCBMultiWindowUtils } from './SCBMultiWindowUtils';
import { SCBFloatManager, MiniFloatSizeAndPos, MiniFloatFollowHandSnapshot } from './SCBFloatManager';
import { HotRect, MultiWindowConstants, OneStepPoint } from './constants/MultiWindowConstants';
import { RecentLayoutManager } from '../../recent/common/RecentLayoutManager';

const TAG = 'SCBOneStepViewModel';
const log = LogHelper.getLogHelper(LogDomain.WINDOW, TAG);

@Observed
export class OneStepModel {
  isVisible: boolean = false;
  isIconVisible: boolean = false;
  isHitHotArea: boolean = false;
  positionX: number = 0;
  positionY: number = 0;
  opacity: number = 0;
  scale: number = 1;
}

@Observed
export class MiniFloatPreviewModel {
  isVisible: boolean = false;
  isExpanded: boolean = false;
  isInHotArea: boolean = false;
  opacity: number = 0;
  posX: number = 0;
  posY: number = 0;
  width: number = 0;
  height: number = 0;
  borderRadius: number = 0;
}

@Observed
export class SCBOneStepViewModel {
  splitModel: OneStepModel;
  floatingModel: OneStepModel;
  midSceneModel: OneStepModel;
  miniFloatPreview: MiniFloatPreviewModel = new MiniFloatPreviewModel();
  splitPreview: MiniFloatPreviewModel = new MiniFloatPreviewModel();
  onGestureChange?: (action: SCBGestureAction) => void;

  bgOpacity: number = 0;
  isOneStepActive: boolean = false;
  /** 落小窗遮罩渐隐中，保持背景层可见直至动画结束 */
  isMiniFloatBgFading: boolean = false;
  isFloatingToCorner: boolean = true;
  isSupportSplitMode: boolean = true;
  isSupportFloatingMode: boolean = true;
  isSupportMidSceneMode: boolean = false;

  private curOneStepState: OneStepState = OneStepState.DEFAULT;
  private prevOneStepState: OneStepState = OneStepState.DEFAULT;
  private screenProperty: SCBScreenProperty = new SCBScreenProperty();
  private containerSession: SCBSceneContainerSession | null = null;
  private scenePanelState: ScenePanelState = ScenePanelState.HOME;
  /** 一步手势开始时初始化一次；手势过程中 UI 与命中判定始终共用这两份 Rect。 */
  public splitHotRect: HotRect = new HotRect();
  public floatingHotRect: HotRect = new HotRect();
  private splitEllipseCenterX: number = 0;
  private splitEllipseCenterY: number = 0;
  private splitEllipseRadiusX: number = 0;
  private splitEllipseRadiusY: number = 0;
  private isOneStepFloatHandled: boolean = false;
  private isOneStepSplitHandled: boolean = false;
  private pendingMiniFloatLayout: MiniFloatSizeAndPos | null = null;
  private pendingFollowHandSnapshot: MiniFloatFollowHandSnapshot | null = null;
  private splitPreviewAnimationToken: number = 0;
  private splitPreviewTargetPosX: number = 0;
  private splitPreviewTargetPosY: number = 0;
  private splitPreviewTargetWidth: number = 0;
  private splitPreviewTargetHeight: number = 0;

  constructor(splitModel: OneStepModel, midSceneModel: OneStepModel, floatingModel: OneStepModel) {
    this.splitModel = splitModel;
    this.floatingModel = floatingModel;
    this.midSceneModel = midSceneModel;
  }

  public static getDefaultSplitModel(): OneStepModel {
    return new OneStepModel();
  }

  public static getDefaultFloatingModel(): OneStepModel {
    return new OneStepModel();
  }

  public static getDefaultMidSceneModel(): OneStepModel {
    return new OneStepModel();
  }

  public getCurOneStepState(): OneStepState {
    return this.curOneStepState;
  }

  public setCurOneStepState(state: OneStepState): void {
    if (this.curOneStepState === state) {
      return;
    }
    this.prevOneStepState = this.curOneStepState;
    this.curOneStepState = state;
    OneStepStateVm.instance.state = state;
    oneStepStateManagerInstance.state = state;
    launcherVisualEffectMgr.triggerDesktopBlurByOneStepState(this.prevOneStepState, state);
  }

  public resetOneStepState(): void {
    this.isOneStepActive = false;
    this.setCurOneStepState(OneStepState.DEFAULT);
    this.resetModels();
    oneStepStateManagerInstance.reset();
  }

  /**
   * 落小窗时渐隐一步遮罩，与小窗入场动画同步，避免桌面突兀闪现。
   */
  public fadeOutForMiniFloatEntry(): void {
    this.isMiniFloatBgFading = true;
    this.miniFloatPreview.isVisible = false;
    this.updateFloatingModel(false, false);
    animateTo({
      duration: MultiWindowConstants.MINI_FLOAT_ANIM_DURATION,
      curve: Curve.Smooth,
      onFinish: () => {
        this.isMiniFloatBgFading = false;
        this.resetOneStepState();
      }
    }, () => {
      this.bgOpacity = 0;
    });
  }

  public consumeOneStepFloatHandled(): boolean {
    const handled = this.isOneStepFloatHandled;
    this.isOneStepFloatHandled = false;
    return handled;
  }

  public consumeOneStepSplitHandled(): boolean {
    const handled = this.isOneStepSplitHandled;
    this.isOneStepSplitHandled = false;
    return handled;
  }

  public consumePendingMiniFloatLayout(): MiniFloatSizeAndPos | null {
    const layout = this.pendingMiniFloatLayout;
    this.pendingMiniFloatLayout = null;
    return layout;
  }

  public consumePendingFollowHandSnapshot(): MiniFloatFollowHandSnapshot | null {
    const snapshot = this.pendingFollowHandSnapshot;
    this.pendingFollowHandSnapshot = null;
    return snapshot;
  }

  public onOneStepStart(screenProperty: SCBScreenProperty, panelState: ScenePanelState,
    containerSession: SCBSceneContainerSession): void {
    this.screenProperty = screenProperty;
    this.containerSession = containerSession;
    this.scenePanelState = panelState;
    this.isOneStepActive = true;
    this.isOneStepFloatHandled = false;
    this.isOneStepSplitHandled = false;
    this.resetModels();
    this.updateHotAreas();
    this.isSupportFloatingMode = this.canSupportFloating(containerSession, panelState);
    this.isSupportSplitMode = this.canSupportSplit(containerSession, panelState);
    this.bgOpacity = 0;
  }

  public onOneStepUpdate(speed: number, pointX: number, pointY: number, offsetY: number,
    gestureEvent?: GestureEvent): void {
    if (!this.isOneStepActive) {
      return;
    }
    if (pointX < 0 || pointY < 0) {
      const screenH = px2vp(this.screenProperty.height);
      const iconReady = this.isFloatIconSwipeReady(offsetY, screenH);
      this.updateFloatingModel(iconReady, iconReady);
      this.floatingModel.opacity = iconReady ? 1 : 0;
      this.updateSplitModel(iconReady, iconReady);
      this.splitModel.opacity = iconReady ? 1 : 0;
      this.floatingModel.isHitHotArea = false;
      this.splitModel.isHitHotArea = false;
      this.miniFloatPreview.isVisible = false;
      this.hideSplitPreview();
      return;
    }
    const screenH = px2vp(this.screenProperty.height);
    const swipeProgress = Math.min(Math.abs(offsetY) / (screenH * 0.2), 1);
    this.bgOpacity = swipeProgress * MultiWindowConstants.ONE_STEP_BG_MAX_OPACITY;
    const iconReady = this.isFloatIconSwipeReady(offsetY, screenH);
    const inFloatHot = this.isSupportFloatingMode && this.checkFloatHotArea(pointX, pointY, gestureEvent);
    const inSplitHot = this.isSupportSplitMode && !inFloatHot &&
      this.checkSplitHotArea(pointX, pointY, gestureEvent);
    if (this.isSupportFloatingMode) {
      // 分屏示意区域展示时隐藏悬浮窗提示，移出后恢复原有提示逻辑。
      const showFloatIcon = iconReady && !inFloatHot && !inSplitHot;
      const showFloatModel = (iconReady || inFloatHot) && !inSplitHot;
      this.updateFloatingModel(showFloatModel, showFloatIcon);
      this.floatingModel.opacity = inFloatHot ? 0 : (showFloatIcon ? 1 : 0);
    }
    if (this.isSupportSplitMode) {
      // 与小窗一致：上滑过阈值后常显；命中热区时保持显示并高亮
      const showSplitIcon = iconReady && !inFloatHot;
      this.updateSplitModel(showSplitIcon || inSplitHot, showSplitIcon || inSplitHot);
      this.splitModel.opacity = (showSplitIcon || inSplitHot) ? 1 : 0;
    }

    this.floatingModel.isHitHotArea = inFloatHot;
    this.splitModel.isHitHotArea = inSplitHot;
    this.miniFloatPreview.isVisible = inFloatHot;
    this.splitPreview.isInHotArea = inSplitHot;
    if (inFloatHot) {
      this.updateMiniFloatLayout();
    }
    if (inSplitHot) {
      this.showSplitPreview();
    } else {
      this.hideSplitPreview();
    }

    if (inFloatHot) {
      this.setCurOneStepState(OneStepState.ENTER_FLOATING);
      return;
    }
    if (inSplitHot) {
      this.setCurOneStepState(OneStepState.ENTER_SPLIT);
      return;
    }
    if (iconReady) {
      this.setCurOneStepState(OneStepState.SHOW_BG_AND_ICON);
      return;
    }
    this.setCurOneStepState(OneStepState.DEFAULT);
  }

  public onOneStepEnd(pointX: number, pointY: number, gestureEvent?: GestureEvent): void {
    if (pointX < 0 || pointY < 0) {
      this.resetOneStepState();
      return;
    }
    const touchPoint = new OneStepPoint(pointX, pointY);
    const inFloatHot = this.isSupportFloatingMode && this.checkFloatHotArea(pointX, pointY, gestureEvent);
    const shouldEnterFloat = this.isSupportFloatingMode && inFloatHot;
    const shouldEnterSplit = this.isSupportSplitMode && !inFloatHot &&
      this.checkSplitHotArea(pointX, pointY, gestureEvent);
    if (shouldEnterFloat) {
      this.isOneStepFloatHandled = true;
      this.pendingFollowHandSnapshot = this.captureReleaseSnapshot();
      this.updateMiniFloatLayout();
      this.miniFloatPreview.isVisible = false;
      this.hideSplitPreview();
      this.updateFloatingModel(false, false);
      this.fireGestureAction(SCBGestureActionId.ONE_STEP_ENTER_FLOATING);
    } else if (shouldEnterSplit) {
      // 保持 ENTER_SPLIT 直至 FSM 判定 isEnterHomeByOneStep，再由 ScenePanel 消费 handled 清理
      this.isOneStepSplitHandled = true;
      this.setCurOneStepState(OneStepState.ENTER_SPLIT);
      this.updateSplitModel(false, false);
      this.hideSplitPreview();
      this.fireGestureAction(SCBGestureActionId.ONE_STEP_ENTER_SPLIT);
    } else if (this.curOneStepState === OneStepState.ENTER_MID_SCENE && this.isInOneStepMidSceneHotArea(touchPoint)) {
      this.fireGestureAction(SCBGestureActionId.ONE_STEP_ENTER_MID_SCENE);
      this.resetOneStepState();
    } else {
      this.resetOneStepState();
    }
  }

  public consumeUpdateEvent(event: GestureEvent, speed: number): void {
    if (event.offsetY >= 0) {
      return;
    }
    const finger = event.fingerList?.[0];
    if (!finger) {
      return;
    }
    // 手势导航回调中的 global 坐标已是 ScenePanel 逻辑坐标（VP）。
    this.onOneStepUpdate(speed, finger.globalX, finger.globalY, event.offsetY, event);
  }

  public consumeEndEvent(event: GestureEvent): void {
    const finger = event.fingerList?.[0];
    if (finger) {
      this.onOneStepEnd(finger.globalX, finger.globalY, event);
      log.showInfo(`consumeEndEvent finger(global:${finger.globalX},${finger.globalY}; display:${finger.displayX},` +
        `${finger.displayY}; local:${finger.localX},${finger.localY}) offset(${event.offsetX},${event.offsetY}) ` +
        `screen(${this.screenProperty.width}x${this.screenProperty.height},rotation:${this.screenProperty.rotation},` +
        `translate:${this.screenProperty.getTranslateX()},${this.screenProperty.getTranslateY()}) ` +
        `handled(float:${this.isOneStepFloatHandled},split:${this.isOneStepSplitHandled})`);
      return;
    }
    this.onOneStepEnd(-1, -1);
  }

  public onOneStepCancel(): void {
    this.isOneStepFloatHandled = false;
    this.isOneStepSplitHandled = false;
    this.resetOneStepState();
  }

  public onEnterOneStepSplitHotArea(_rotation: number): void {
    // 保留接口兼容性；热区位置在一步手势开始时初始化，手势过程中不随旋转更新。
  }

  public onEnterOneStepFloatingHotArea(_rotation: number): void {
    // 保留接口兼容性；热区位置在一步手势开始时初始化，手势过程中不随旋转更新。
  }

  public doBgAndIconFastAnimationIfNeed(pointX: number, pointY: number): void {
    const screenH = px2vp(this.screenProperty.height);
    const progress = Math.min(Math.max(pointY / (screenH * MultiWindowConstants.ONE_STEP_BG_SHOW_RATIO), 0), 1);
    this.bgOpacity = progress * MultiWindowConstants.ONE_STEP_BG_MAX_OPACITY;
    const iconScale = 0.85 + progress * 0.15;
    this.splitModel.scale = iconScale;
    this.floatingModel.scale = iconScale;
    this.splitModel.opacity = progress;
    const iconReady = this.isFloatIconSwipeReady(-pointY, screenH);
    this.floatingModel.opacity = iconReady ? progress : 0;
    this.updateFloatingModel(iconReady, iconReady);
  }

  /** 上滑位移超过屏高比例后才显示一步小窗提示图标 */
  private isFloatIconSwipeReady(offsetY: number, screenH: number): boolean {
    if (offsetY >= 0) {
      return false;
    }
    return Math.abs(offsetY) >= screenH * MultiWindowConstants.ONE_STEP_FLOAT_ICON_SHOW_RATIO;
  }

  public floatingWindowAvoidAnim(index: number): void {
    if (index < 0) {
      return;
    }
  }

  public setFloatingModelParamsForPad(): void {
    if (SCBFloatManager.getInstance().isLandscapeFloat(this.screenProperty)) {
      this.isFloatingToCorner = true;
    }
  }

  public isInEllipseArea(point: OneStepPoint): boolean {
    if (this.splitEllipseRadiusX <= 0 || this.splitEllipseRadiusY <= 0) {
      return false;
    }
    const dx = (point.x - this.splitEllipseCenterX) / this.splitEllipseRadiusX;
    const dy = (point.y - this.splitEllipseCenterY) / this.splitEllipseRadiusY;
    return dx * dx + dy * dy <= 1;
  }

  public isInRectangleArea(rect: HotRect, point: OneStepPoint): boolean {
    return point.x >= rect.left && point.x <= rect.right && point.y >= rect.top && point.y <= rect.bottom;
  }

  public isInOneStepMidSceneHotArea(point: OneStepPoint): boolean {
    return false;
  }

  private canSupportFloating(containerSession: SCBSceneContainerSession, panelState: ScenePanelState): boolean {
    if (panelState !== ScenePanelState.FULLSCENE && panelState !== ScenePanelState.SPLIT) {
      return false;
    }
    // one-step / 完整分屏前台：禁用悬浮窗热区
    if (containerSession.isOneStepSplit() || containerSession.isSplitView()) {
      return false;
    }
    if (containerSession.isFloat) {
      return false;
    }
    if (SCBFloatManager.getInstance().hasOccupyingFloatSession(this.screenProperty)) {
      return false;
    }
    const primarySession = containerSession.primarySession;
    if (!primarySession?.isSupportFloatingMode()) {
      return false;
    }
    if (SCBMultiWindowUtils.isFoldableDeviceExpanded() && SCBMultiWindowUtils.isVertical(this.screenProperty.rotation)) {
      return true;
    }
    return panelState === ScenePanelState.FULLSCENE && !containerSession.isSplit;
  }

  private canSupportSplit(containerSession: SCBSceneContainerSession, panelState: ScenePanelState): boolean {
    if (panelState === ScenePanelState.RECENT) {
      return false;
    }
    // one-step / 完整分屏前台：禁用分屏热区
    if (containerSession.isOneStepSplit() || containerSession.isSplitView()) {
      return false;
    }
    if (containerSession.isFloat) {
      return false;
    }
    const primarySession = containerSession.primarySession;
    if (!primarySession?.isSupportSplitMode()) {
      return false;
    }
    return true;
  }

  private isInFloatingHotArea(pointX: number, pointY: number): boolean {
    return this.isInRectangleArea(this.floatingHotRect, new OneStepPoint(pointX, pointY));
  }

  private isInSplitHotArea(pointX: number, pointY: number): boolean {
    return this.isInRectangleArea(this.splitHotRect, new OneStepPoint(pointX, pointY));
  }

  /**
   * 分屏热区：优先手指落点；跟手缩放到可操作量级后，再以应用左上角/窗口与左上热区重叠判定。
   */
  private checkSplitHotArea(pointX: number, pointY: number, gestureEvent?: GestureEvent): boolean {
    if (this.isInSplitHotArea(pointX, pointY)) {
      return true;
    }
    if (!gestureEvent) {
      return false;
    }
    if (!this.isFloatHotGestureReady(gestureEvent)) {
      return false;
    }
    const appBounds = this.calcAppFollowHandBounds(gestureEvent);
    if (this.isInSplitHotArea(appBounds.left, appBounds.top)) {
      return true;
    }
    return this.isRectsOverlap(appBounds, this.splitHotRect);
  }

  /**
   * 读取跟手态应用当前缩放（与 ZoomFollowingAnimations.updateAppZoomView 写入容器的一致）。
   */
  private getFollowHandAppScale(gestureEvent?: GestureEvent): number {
    const containerScale = this.containerSession?.needRenderScale.scaleX;
    if (containerScale !== undefined && containerScale > 0 && containerScale <= 1) {
      return containerScale;
    }
    if (!gestureEvent || gestureEvent.offsetY >= 0) {
      return 1;
    }
    const screenH = px2vp(this.screenProperty.height);
    return RecentLayoutManager.getFollowingScaleForApp(gestureEvent.offsetY, screenH);
  }

  /**
   * 浮窗热区触发阈值 = 小窗视觉宽度占屏比（MINI_FLOAT_WIDTH_RATIO）。
   * 与 getFollowingScaleForApp 对应：scale 到 0.42 约需上滑 32% 屏高，此时应用才缩到落位小窗量级。
   */
  private getFloatHotMinAppScale(): number {
    return MultiWindowConstants.MINI_FLOAT_WIDTH_RATIO;
  }

  /** 跟手缩放未达小窗量级时，不判定浮窗热区 */
  private isFloatHotGestureReady(gestureEvent?: GestureEvent): boolean {
    if (!gestureEvent || gestureEvent.offsetY >= 0) {
      return false;
    }
    return this.getFollowHandAppScale(gestureEvent) <= this.getFloatHotMinAppScale();
  }

  /**
   * 跟手拖动时手指未必在右上角：用应用窗口与热区的关系判定，而非仅右上角点。
   * 优先看左上角（与小窗落位锚点一致）；并与热区求交，避免右上越过屏幕右缘后判出热区。
   */
  private checkFloatHotArea(pointX: number, pointY: number, gestureEvent?: GestureEvent): boolean {
    if (this.isInFloatingHotArea(pointX, pointY)) {
      return true;
    }
    if (!gestureEvent) {
      return false;
    }
    if (!this.isFloatHotGestureReady(gestureEvent)) {
      return false;
    }
    const appBounds = this.calcAppFollowHandBounds(gestureEvent);
    const topLeft = new OneStepPoint(appBounds.left, appBounds.top);
    if (this.isInFloatingHotArea(topLeft.x, topLeft.y)) {
      return true;
    }
    return this.isRectsOverlap(appBounds, this.floatingHotRect);
  }

  /** 与 ZoomFollowingAnimations.updateAppZoomView 同一套位移/缩放计算跟手应用边界 */
  private calcAppFollowHandBounds(gestureEvent: GestureEvent): HotRect {
    const screenH = px2vp(this.screenProperty.height);
    const screenW = px2vp(this.screenProperty.width);
    const container = this.containerSession;
    let centerX: number;
    let centerY: number;
    let scale: number;
    if (container && container.needRenderScale.scaleX > 0 && container.needRenderScale.scaleX <= 1) {
      scale = container.needRenderScale.scaleX;
      const transX = container.needRenderTranslate.translateX;
      const transY = container.needRenderTranslate.translateY;
      centerX = screenW / 2 + transX;
      centerY = screenH / 2 + transY;
    } else {
      const offsetX = gestureEvent.offsetX;
      const offsetY = gestureEvent.offsetY;
      scale = RecentLayoutManager.getFollowingScaleForApp(offsetY, screenH);
      const prevScale = container?.needRenderScale.scaleY ?? scale;
      const transY = RecentLayoutManager.getFollowingTranslateYForApp(offsetY, screenH, prevScale);
      const scaleTranslateX = RecentLayoutManager.getTranslateXByScaleAndTouchPosX(gestureEvent, scale, screenW);
      const transX = offsetX * scale + scaleTranslateX;
      centerX = screenW / 2 + transX;
      centerY = screenH / 2 + transY;
    }
    const halfW = screenW * scale / 2;
    const halfH = screenH * scale / 2;
    return new HotRect(centerX - halfW, centerY - halfH, centerX + halfW, centerY + halfH);
  }

  private isRectsOverlap(a: HotRect, b: HotRect): boolean {
    return a.left < b.right && a.right > b.left && a.top < b.bottom && a.bottom > b.top;
  }

  private captureReleaseSnapshot(): MiniFloatFollowHandSnapshot {
    const container = this.containerSession;
    if (!container) {
      return new MiniFloatFollowHandSnapshot(1, 0, 0, 0, 0);
    }
    return SCBFloatManager.getInstance().captureFollowHandSnapshot(container);
  }

  private updateMiniFloatLayout(): void {
    const mini = SCBFloatManager.getInstance().calcMiniFloatSizeAndPos(this.screenProperty);
    this.pendingMiniFloatLayout = mini;
    this.miniFloatPreview.posX = mini.posX;
    this.miniFloatPreview.posY = mini.posY;
    this.miniFloatPreview.width = px2vp(mini.baseW);
    this.miniFloatPreview.height = px2vp(mini.baseH);
    this.miniFloatPreview.borderRadius = SCBFloatManager.getInstance().calcMiniFloatBorderRadiusVp();
  }

  private updateSplitPreviewLayout(): void {
    const screenW = px2vp(this.screenProperty.width);
    const screenH = px2vp(this.screenProperty.height);
    const isVertical = SCBMultiWindowUtils.isVertical(this.screenProperty.rotation);
    const floatManager = SCBFloatManager.getInstance();
    this.splitPreviewTargetPosX = 0;
    this.splitPreviewTargetPosY = isVertical ? floatManager.getStatusBarHeightVp() : 0;
    this.splitPreviewTargetWidth = isVertical ? screenW : screenW *
      MultiWindowConstants.ONE_STEP_SPLIT_PREVIEW_WIDTH_RATIO;
    this.splitPreviewTargetHeight = isVertical ? screenH *
      MultiWindowConstants.ONE_STEP_SPLIT_PREVIEW_HEIGHT_RATIO : screenH;
    this.splitPreview.borderRadius = MultiWindowConstants.ONE_STEP_SPLIT_PREVIEW_BORDER_RADIUS;
    if (!this.splitPreview.isVisible) {
      this.splitPreview.posX = this.splitPreviewTargetPosX;
      this.splitPreview.posY = this.splitPreviewTargetPosY;
      this.splitPreview.width = this.splitPreviewTargetWidth;
      this.splitPreview.height = this.splitPreviewTargetHeight;
    }
  }

  private showSplitPreview(): void {
    if (this.splitPreview.isExpanded) {
      return;
    }
    this.splitPreview.isInHotArea = true;
    const hotWidth = Math.max(this.splitHotRect.right - this.splitHotRect.left, 1);
    const hotHeight = Math.max(this.splitHotRect.bottom - this.splitHotRect.top, 1);
    const animationToken = ++this.splitPreviewAnimationToken;
    if (!this.splitPreview.isVisible) {
      this.splitPreview.posX = this.splitHotRect.left;
      this.splitPreview.posY = this.splitHotRect.top;
      this.splitPreview.width = hotWidth;
      this.splitPreview.height = hotHeight;
    }
    this.splitPreview.isVisible = true;
    this.splitPreview.isExpanded = true;
    this.splitPreview.opacity = 1;
    animateTo({
      duration: MultiWindowConstants.ONE_STEP_SPLIT_PREVIEW_ANIM_DURATION,
      curve: Curve.Smooth,
      onFinish: () => {
        if (animationToken !== this.splitPreviewAnimationToken) {
          return;
        }
        this.splitPreview.posX = this.splitPreviewTargetPosX;
        this.splitPreview.posY = this.splitPreviewTargetPosY;
        this.splitPreview.width = this.splitPreviewTargetWidth;
        this.splitPreview.height = this.splitPreviewTargetHeight;
      }
    }, () => {
      this.splitPreview.posX = this.splitPreviewTargetPosX;
      this.splitPreview.posY = this.splitPreviewTargetPosY;
      this.splitPreview.width = this.splitPreviewTargetWidth;
      this.splitPreview.height = this.splitPreviewTargetHeight;
    });
  }

  private hideSplitPreview(): void {
    this.splitPreview.isInHotArea = false;
    if (!this.splitPreview.isVisible || !this.splitPreview.isExpanded) {
      return;
    }
    const hotWidth = Math.max(this.splitHotRect.right - this.splitHotRect.left, 1);
    const hotHeight = Math.max(this.splitHotRect.bottom - this.splitHotRect.top, 1);
    const animationToken = ++this.splitPreviewAnimationToken;
    this.splitPreview.isExpanded = false;
    animateTo({
      duration: MultiWindowConstants.ONE_STEP_SPLIT_PREVIEW_ANIM_DURATION,
      curve: Curve.Smooth,
      onFinish: () => {
        if (animationToken !== this.splitPreviewAnimationToken) {
          return;
        }
        this.splitPreview.isVisible = false;
        this.splitPreview.opacity = 0;
        this.splitPreview.posX = this.splitHotRect.left;
        this.splitPreview.posY = this.splitHotRect.top;
        this.splitPreview.width = hotWidth;
        this.splitPreview.height = hotHeight;
      }
    }, () => {
      this.splitPreview.posX = this.splitHotRect.left;
      this.splitPreview.posY = this.splitHotRect.top;
      this.splitPreview.width = hotWidth;
      this.splitPreview.height = hotHeight;
      this.splitPreview.opacity = 0;
    });
  }

  /** 按当前屏幕形态初始化固定的本地热区，旋转回调不参与一步手势中的坐标计算。 */
  private updateHotAreas(): void {
    const screenW = px2vp(this.screenProperty.width);
    const screenH = px2vp(this.screenProperty.height);
    const floatManager = SCBFloatManager.getInstance();
    const marginH = MultiWindowConstants.MINI_FLOAT_RIGHT_MARGIN_VP;
    const marginTop = floatManager.calcMiniFloatAnchorTopVp();
    const hotW = screenW * MultiWindowConstants.ONE_STEP_FLOAT_HOT_WIDTH_RATIO;
    const hotH = screenH * MultiWindowConstants.ONE_STEP_FLOAT_HOT_HEIGHT_RATIO;
    const floatRight = screenW - marginH;
    const floatLeft = floatRight - hotW;
    const floatTop = marginTop;
    const floatBottom = floatTop + hotH;
    this.floatingHotRect = new HotRect(floatLeft, floatTop, floatRight, floatBottom);
    this.floatingModel.positionX = (floatLeft + floatRight) / 2;
    this.floatingModel.positionY = floatTop + MultiWindowConstants.ONE_STEP_ICON_SIZE;
    this.updateMiniFloatLayout();

    // 左上角分屏热区，与右上角小窗热区对称
    const splitLeft = marginH;
    const splitTop = marginTop;
    const splitRight = splitLeft + hotW;
    const splitBottom = splitTop + hotH;
    this.splitHotRect = new HotRect(splitLeft, splitTop, splitRight, splitBottom);
    this.splitEllipseCenterX = (splitLeft + splitRight) / 2;
    this.splitEllipseCenterY = (splitTop + splitBottom) / 2;
    this.splitEllipseRadiusX = hotW / 2;
    this.splitEllipseRadiusY = hotH / 2;
    this.splitModel.positionX = this.splitEllipseCenterX;
    this.splitModel.positionY = this.splitEllipseCenterY;

    this.updateSplitPreviewLayout();
  }

  private updateSplitModel(visible: boolean, iconVisible: boolean): void {
    this.splitModel.isVisible = visible;
    this.splitModel.isIconVisible = iconVisible;
  }

  private updateFloatingModel(visible: boolean, iconVisible: boolean): void {
    this.floatingModel.isVisible = visible;
    this.floatingModel.isIconVisible = iconVisible;
  }

  private resetModels(): void {
    this.splitPreviewAnimationToken++;
    this.bgOpacity = 0;
    this.isMiniFloatBgFading = false;
    this.updateSplitModel(false, false);
    this.updateFloatingModel(false, false);
    this.midSceneModel.isVisible = false;
    this.midSceneModel.isIconVisible = false;
    this.midSceneModel.isHitHotArea = false;
    this.splitModel.isHitHotArea = false;
    this.floatingModel.isHitHotArea = false;
    this.miniFloatPreview.isVisible = false;
    this.splitPreview.isVisible = false;
    this.splitPreview.isExpanded = false;
    this.splitPreview.isInHotArea = false;
    this.splitPreview.opacity = 0;
    this.pendingMiniFloatLayout = null;
    this.pendingFollowHandSnapshot = null;
    this.splitModel.opacity = 0;
    this.floatingModel.opacity = 0;
    this.splitModel.scale = 1;
    this.floatingModel.scale = 1;
  }

  private fireGestureAction(actionId: SCBGestureActionId): void {
    if (!this.onGestureChange || !this.containerSession) {
      log.showError(`fireGestureAction failed action=${actionId}`);
      return;
    }
    const options: SCBGestureActionOption = {
      id: actionId,
      screenId: this.screenProperty.screenId,
      containerId: this.containerSession.containerId
    };
    const primarySession = this.containerSession.primarySession;
    if (primarySession?.sceneInfo.persistentId !== undefined) {
      options.sessionId = primarySession.sceneInfo.persistentId;
    }
    this.onGestureChange(new SCBGestureAction(options));
  }
}
