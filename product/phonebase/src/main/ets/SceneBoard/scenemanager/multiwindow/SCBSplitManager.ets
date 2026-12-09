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

import { CheckEmptyUtils, LogDomain, LogHelper } from '@ohos/basicutils';
import {
  SCBDividerParam,
  SCBKeyboardManager,
  SCBKeyboardSession,
  SCBSceneContainerSession,
  SCBSceneContainerState,
  SCBSceneInfo,
  SCBSceneMode,
  SCBScenePanelManager,
  SCBSceneSession,
  SCBSceneSessionManager,
  SCBScreenProperty,
  SCBScreenSessionManager,
  SCBSessionRect,
  SceneInfoAdapterUtil,
  SplitStyle,
  windowMgr,
} from '@ohos/windowscene';

import sceneSessionManager from '@ohos.sceneSessionManager';
import { DividerStyleConstants, SCBConstants, WindowConstants } from '@ohos/commonconstants';
import { DeviceHelper, IconResourceManager } from '@ohos/frameworkwrapper';
import { image } from '@kit.ImageKit';
import { SCBRotateUtils } from '../utils/SCBRotateUtils';

const TAG = 'SCBSplitManager';
const log: LogHelper = LogHelper.getLogHelper(LogDomain.SCB, TAG);
const BASE_DENSITY: number = 160;
const SWAP_SPLIT_ANIM_DURATION: number = 1000;

/** 分屏键盘避让缓存：记录避让前的基准状态，键盘收起或不再遮挡时用于还原 */
interface SplitKeyboardAvoidCache {
  screenId: number;
  screenHeight: number;
  /** 触发键盘那一屏的 persistentId */
  callingPaneId: number;
  /** 避让前该屏的底边（px），作为位移基准 */
  baseCallingBottomPx: number;
  /** 避让前的 containerTranYPct，还原用 */
  originTranYPct: number;
  /** 本次避让实际写入的 containerTranYPct，用于判断当前位移是否仍由避让产生 */
  appliedTranYPct: number;
}

export class SCBSplitManager {
  public static readonly SWAP_SPLIT_ANIM_DURATION_MS: number = SWAP_SPLIT_ANIM_DURATION;
  private isSwapSplitAnimating: boolean = false;
  private lastSwapSplitFinishTs: number = 0;

  /** 键盘避让缓存（containerId → 避让前基准状态） */
  private keyboardAvoidCacheMap: Map<number, SplitKeyboardAvoidCache> = new Map();

  /** 避让后分屏区域底边与键盘之间保留的间隙 */
  private static readonly KEYBOARD_AVOID_GAP_PX: number = 16;
  /**
   * Get the singleton of the SCBSplitManager.
   */
  static getInstance(): SCBSplitManager {
    if (!globalThis.SCBSplitManagerInstance) {
      globalThis.SCBSplitManagerInstance = new SCBSplitManager();
    }
    return globalThis.SCBSplitManagerInstance;
  }

  private constructor() {
  }

  public checkIsSwapSplitAnimating(): boolean {
    return this.isSwapSplitAnimating;
  }

  public isSwapSplitInGuardWindow(guardMs: number): boolean {
    return Date.now() - this.lastSwapSplitFinishTs < guardMs;
  }

  /** Split Combo 专属 — 社区版无系统层 API，空实现占位 */
  public updateActiveSplitComboLayout(_containerSession: SCBSceneContainerSession): void {
    // no-op
  }

  public notifySplitLayoutChangedAfterEffectiveDrag(_containerSession: SCBSceneContainerSession): void {
    // Split Combo 专属 — 社区版无系统层 API，空实现占位
  }

  public saveSplitCombo(_containerSession: SCBSceneContainerSession, onComplete?: () => void): void {
    // Split Combo 专属 — 社区版无系统层 API，空实现
    onComplete?.();
  }

  public buildSceneInfoFromSplitComboApp(_app: object, _windowMode: SCBSceneMode,
    _screenId: number): SCBSceneInfo | null {
    // Split Combo 专属 — 社区版无系统层 API，空实现
    return null;
  }

  public enterSplitComboDirect(_containerSession: SCBSceneContainerSession, _comboInfo: object,
    _screenProperty: SCBScreenProperty): void {
    // Split Combo 专属 — 社区版无系统层 API，空实现
  }

  /**
   * 计算分屏窗口 rect（常规分屏布局工具方法）
   * @param screenProperty 屏幕信息
   * @param dividerParam 分屏参数
   * @param isSplitPrimary 是否主分屏
   * @returns 分屏窗口的rect信息
   */
  private getSplitCurrRect(screenProperty: SCBScreenProperty, dividerParam: SCBDividerParam, isSplitPrimary: boolean): SCBSessionRect {
    const width: number = this.getSplitWidthPx(screenProperty, dividerParam, isSplitPrimary);
    const height: number = this.getSplitHeightPx(screenProperty, dividerParam, isSplitPrimary);
    let topThreshold = Math.round(windowMgr.getWindowPosition(WindowConstants.WINDOW_NAME_STATUS_BAR).height);
    if (dividerParam.isExpandUpDownSplit()) {
      if (isSplitPrimary) {
        return new SCBSessionRect(0, topThreshold, width, height);
      } else {
        const primaryHeight: number = this.getSplitHeightPx(screenProperty, dividerParam, true);
        return new SCBSessionRect(0, topThreshold + primaryHeight + this.getDividerWidthPx(),
          width, height);
      }
    } else {
      if (isSplitPrimary) {
        return new SCBSessionRect(0, topThreshold, Math.round(width), height);
      } else {
        return new SCBSessionRect(screenProperty.width - width, topThreshold, Math.round(width), height);
      }
    }
  }

  private getSplitWidthPx(screenProperty: SCBScreenProperty, dividerParam: SCBDividerParam,
    needPrimaryWidth: boolean): number {
    if (dividerParam.isSplitPrimaryMode === needPrimaryWidth) {
      return Number.parseFloat(dividerParam.primary.width) * 0.01 * screenProperty.width;
    }
    return Number.parseFloat(dividerParam.secondary.width) * 0.01 * screenProperty.width;
  }

  private getSplitHeightPx(screenProperty: SCBScreenProperty, dividerParam: SCBDividerParam,
    needPrimaryHeight: boolean): number {
    if (dividerParam.isSplitPrimaryMode === needPrimaryHeight) {
      return Number.parseFloat(dividerParam.primary.height) * 0.01 * screenProperty.height;
    }
    return Number.parseFloat(dividerParam.secondary.height) * 0.01 * screenProperty.height;
  }

  private getDividerWidthPx(): number {
    return vp2px(DividerStyleConstants.DIVIDER_HEIGHT);
  }

  public refreshSplitContainer(containerSession: SCBSceneContainerSession, screenProperty: SCBScreenProperty, withDfx: boolean = false): void {
    const isSameScreen = containerSession.screenProperty.screenId === screenProperty.screenId;
    if (containerSession.isSplit && !containerSession.isPairSplitAnimating &&
      isSameScreen && containerSession.primarySession) {
      const currentDpi = SCBSceneSessionManager.getInstance().getCurrentDensityDpi();
      let density: number = currentDpi > 0 ? currentDpi / BASE_DENSITY : vp2px(1);
      let priRect = this.getSplitCurrRect(screenProperty, containerSession.dividerParam, true);
      let secRect = this.getSplitCurrRect(screenProperty, containerSession.dividerParam, false);
      log.showInfo(`refreshSplitContainer: priRect ${priRect.printPx()}, secRect ${secRect.printPx()}`);
      const priParam = containerSession.dividerParam.isSplitPrimaryMode ?
        containerSession.dividerParam.primary : containerSession.dividerParam.secondary;
      const secParam = containerSession.dividerParam.isSplitPrimaryMode ?
        containerSession.dividerParam.secondary : containerSession.dividerParam.primary;
      const dividerWidthPx = vp2px(DividerStyleConstants.DIVIDER_HEIGHT);
      if (containerSession.dividerParam.isExpandUpDownSplit()) {
        const primaryHeight = Number.parseFloat(priParam.height) * 0.01 * screenProperty.height;
        const secondaryHeight = Number.parseFloat(secParam.height) * 0.01 * screenProperty.height;
        const halfHeight = (primaryHeight + secondaryHeight + dividerWidthPx) / 2;
        const secHeight = Math.max(secRect.height.getPx(), Math.min(halfHeight, secParam.minHeight * density));
        priRect.setSizeNum(Math.round(priRect.width.getPx()),
          Math.round(Math.max(priRect.height.getPx(), Math.min(halfHeight, priParam.minHeight * density))));
        secRect.setSizeNum(Math.round(secRect.width.getPx()), Math.round(secHeight));
        secRect.setPosNum(Math.round(secRect.left.getPx()), Math.round(dividerWidthPx +
        priRect.top.getPx() + primaryHeight - Math.round(secHeight) + secHeight));
        priRect.setPosNum(Math.round(priRect.left.getPx()), Math.round(priRect.top.getPx() -
        priRect.height.getPx() + primaryHeight));
      } else {
        const primaryWidth = Number.parseFloat(priParam.width) * 0.01 * screenProperty.width;
        const halfWidth = (screenProperty.width - dividerWidthPx) / 2;
        const secWidth = Math.max(secRect.width.getPx(), Math.min(halfWidth, secParam.minWidth * density));
        priRect.setSizeNum(Math.round(Math.max(priRect.width.getPx(),
          Math.min(halfWidth, priParam.minWidth * density))), Math.round(priRect.height.getPx()));
        secRect.setSizeNum(Math.round(secWidth), Math.round(secRect.height.getPx()));
        secRect.setPosNum(Math.round(primaryWidth + dividerWidthPx +
        priRect.left.getPx() - Math.round(secWidth) + secWidth), Math.round(priRect.top.getPx()));
        priRect.setPosNum(Math.round(primaryWidth - priRect.width.getPx() +
        priRect.left.getPx()), Math.round(priRect.top.getPx()));
      }
      if (withDfx) {
        log.showInfo(`refreshSplitContainer: primary ${priRect.printPx()}, secondary ${secRect.printPx()}`);
      }
      if (containerSession.primarySession?.sceneInfo.windowMode === SCBSceneMode.PRIMARY) {
        containerSession.primarySession?.updateRect(priRect.left, priRect.top, priRect.width, priRect.height);
        containerSession.secondarySession?.updateRect(secRect.left, secRect.top, secRect.width, secRect.height);
      } else {
        containerSession.secondarySession?.updateRect(priRect.left, priRect.top, priRect.width, priRect.height);
        containerSession.primarySession?.updateRect(secRect.left, secRect.top, secRect.width, secRect.height,);
      }
      this.updateSubSession(containerSession);
    }
  }

  private updateSubSession(containerSession: SCBSceneContainerSession): void {
    if (containerSession.primarySession instanceof SCBSceneSession) {
      let primarySession: SCBSceneSession = containerSession.primarySession as SCBSceneSession;
      primarySession.subSessionList.forEach((item) => {
        item.notifyParentRectChange(primarySession.currRect, sceneSessionManager.SessionSizeChangeReason.UNDEFINED,
          primarySession.sceneInfo.screenId);
      });
    }

    if (containerSession.secondarySession instanceof SCBSceneSession) {
      let secondarySession: SCBSceneSession = containerSession.secondarySession as SCBSceneSession;
      secondarySession.subSessionList.forEach((item) => {
        item.notifyParentRectChange(secondarySession.currRect, sceneSessionManager.SessionSizeChangeReason.UNDEFINED,
          secondarySession.sceneInfo.screenId);
      });
    }
  }

  /**
   * 分屏键盘避让：键盘显隐/高度变化时，把整个分屏区域整体上移，使其底边落到键盘上方。
   * 判据：触发键盘那一屏的底边越过避让线（getKeyboardPanelRealRect().top - 间隙）才避让，其余情况还原。
   * 位移通过 dividerParam.containerTranYPct 实现（one-step 预分屏同款字段），
   * 分割条、两屏的 posY 与 session rect 都会随该字段同步。
   */
  public avoidSplitForKeyboard(isKeyboardShow: boolean): void {
    const limitBottom: number = isKeyboardShow ? this.getKeyboardAvoidLimitBottom() : 0;
    const containers = SCBScenePanelManager.getInstance().getSceneContainerSessionList();
    log.showInfo(`avoidSplitForKeyboard, isKeyboardShow:${isKeyboardShow}, limitBottom:${limitBottom}, ` +
      `containerCnt:${containers?.length}`);
    containers?.forEach((container: SCBSceneContainerSession) => {
      if (!this.canAvoidContainerForKeyboard(container) || limitBottom <= 0) {
        this.restoreSplitKeyboardAvoid(container);
        return;
      }
      this.applySplitKeyboardAvoid(container, limitBottom);
    });
    if (limitBottom <= 0) {
      this.keyboardAvoidCacheMap.clear();
    }
  }

  /** 避让线：键盘面板真实上沿（由 avoidHeight 换算，即输入框底边位置）减去间隙；不可用时返回 0 */
  private getKeyboardAvoidLimitBottom(): number {
    const keyboardSession = SCBKeyboardManager.getInstance().getKeyboardSession();
    if (keyboardSession === undefined || keyboardSession === null) {
      return 0;
    }
    const panelRect: SCBSessionRect | undefined = keyboardSession.getKeyboardPanelRealRect();
    if (panelRect === undefined || panelRect === null) {
      return 0;
    }
    const keyboardTop: number = panelRect.top.getPx();
    if (keyboardTop <= 0) {
      return 0;
    }
    return keyboardTop - SCBSplitManager.KEYBOARD_AVOID_GAP_PX;
  }

  private applySplitKeyboardAvoid(containerSession: SCBSceneContainerSession, limitBottom: number): void {
    const screenProperty: SCBScreenProperty = containerSession.screenProperty;
    const screenHeight: number = screenProperty.height;
    if (screenHeight <= 0) {
      return;
    }
    const callingRect: SCBSessionRect | undefined = this.getKeyboardCallingPaneRect(containerSession);
    const callingPaneId: number = this.getKeyboardCallingPaneId(containerSession);
    if (!callingRect || callingPaneId < 0) {
      // 键盘宿主不在本容器，本容器不需要避让
      this.restoreSplitKeyboardAvoid(containerSession);
      return;
    }
    let cache: SplitKeyboardAvoidCache | undefined = this.keyboardAvoidCacheMap.get(containerSession.containerId);
    if (cache !== undefined && (cache.callingPaneId !== callingPaneId || cache.screenId !== screenProperty.screenId ||
      cache.screenHeight !== screenHeight)) {
      // 宿主屏或屏幕几何变化，先还原再按新基准重算，避免位移叠加
      this.restoreSplitKeyboardAvoid(containerSession);
      cache = undefined;
    }
    if (cache === undefined) {
      const baseTranYPct: number = containerSession.dividerParam.containerTranYPct;
      cache = {
        screenId: screenProperty.screenId,
        screenHeight: screenHeight,
        callingPaneId: callingPaneId,
        baseCallingBottomPx: callingRect.top.getPx() + callingRect.height.getPx(),
        originTranYPct: baseTranYPct,
        appliedTranYPct: baseTranYPct
      };
      this.keyboardAvoidCacheMap.set(containerSession.containerId, cache);
    }
    const offsetPx: number = Math.round(cache.baseCallingBottomPx - limitBottom);
    if (offsetPx <= 0) {
      log.showInfo(`[SCBSplit] keyboard avoid skip(no overlap) container:${containerSession.containerId}, ` +
        `baseBottom:${cache.baseCallingBottomPx}, limit:${limitBottom}`);
      this.restoreSplitKeyboardAvoid(containerSession);
      return;
    }
    const newTranYPct: number = cache.originTranYPct - offsetPx / screenHeight;
    log.showWarn(`[SCBSplit] keyboard avoid lift container:${containerSession.containerId}, offsetPx:${offsetPx}, ` +
      `containerTranYPct ${cache.originTranYPct} -> ${newTranYPct}`);
    cache.appliedTranYPct = newTranYPct;
    containerSession.dividerParam.containerTranYPct = newTranYPct;
    this.updateSplitLayoutForKeyboardAvoid(containerSession);
  }

  private restoreSplitKeyboardAvoid(containerSession: SCBSceneContainerSession): void {
    const cache: SplitKeyboardAvoidCache | undefined =
      this.keyboardAvoidCacheMap.get(containerSession.containerId);
    if (cache === undefined) {
      return;
    }
    this.keyboardAvoidCacheMap.delete(containerSession.containerId);
    if (!containerSession.isSplit) {
      return;
    }
    const curTranYPct: number = containerSession.dividerParam.containerTranYPct;
    // 位移已被外部流程（旋转重新布局等）改掉，说明缓存基准已失效，直接丢弃，不做事后补偿
    if (curTranYPct !== cache.appliedTranYPct) {
      return;
    }
    if (curTranYPct === cache.originTranYPct) {
      return;
    }
    log.showWarn(`[SCBSplit] keyboard avoid restore container:${containerSession.containerId}, ` +
      `containerTranYPct ${curTranYPct} -> ${cache.originTranYPct}`);
    containerSession.dividerParam.containerTranYPct = cache.originTranYPct;
    this.updateSplitLayoutForKeyboardAvoid(containerSession);
  }

  /**
   * 旋转时复位键盘避让：避让位移按屏幕高度百分比保存，跨旋转后 px 基准已变
   * （横屏算出的比例到竖屏会被放大成整块黑区），且旋转重排会继续沿用该字段，
   * 因此旋转时先撤回到基准，再按新屏幕属性重排一次。
   *
   * @param containerSession 分屏容器
   * @param screenProperty 旋转后的屏幕属性（此时容器的 screenProperty 还是旧值）
   * @param reason 尺寸变化原因，用于透传给 session
   */
  public resetKeyboardAvoidOnRotation(containerSession: SCBSceneContainerSession,
    screenProperty: SCBScreenProperty,
    reason?: sceneSessionManager.SessionSizeChangeReason): void {
    const cache: SplitKeyboardAvoidCache | undefined =
      this.keyboardAvoidCacheMap.get(containerSession.containerId);
    if (cache === undefined) {
      return;
    }
    this.keyboardAvoidCacheMap.delete(containerSession.containerId);
    if (!containerSession.isSplit) {
      return;
    }
    const curTranYPct: number = containerSession.dividerParam.containerTranYPct;
    if (curTranYPct !== cache.appliedTranYPct || curTranYPct === cache.originTranYPct) {
      return;
    }
    log.showWarn(`[SCBSplit] keyboard avoid reset on rotation container:${containerSession.containerId}, ` +
      `containerTranYPct ${curTranYPct} -> ${cache.originTranYPct}`);
    containerSession.dividerParam.containerTranYPct = cache.originTranYPct;
    this.updateSplitLayoutForKeyboardAvoid(containerSession, screenProperty, reason);
  }

  /**
   * 上移后必须同时刷新分屏堆叠位置、分割条位置和 session rect，三者才同步。
   * 注意：这里不能调 refreshSplitContainer —— 它按 size pct + 状态栏重算 rect，
   * 会丢掉 containerTranYPct 带来的位移。
   */
  private updateSplitLayoutForKeyboardAvoid(containerSession: SCBSceneContainerSession,
    screenProperty?: SCBScreenProperty,
    reason?: sceneSessionManager.SessionSizeChangeReason): void {
    const targetScreenProperty: SCBScreenProperty = screenProperty ?? containerSession.screenProperty;
    containerSession.dividerParam.updateSplitStackPositionAndSize(targetScreenProperty);
    containerSession.dividerParam.updateDividerPosition();
    containerSession.updateSessionRectForSplit(targetScreenProperty, false, reason);
  }

  /** 取触发键盘那一屏的 rect；键盘宿主不在本容器时返回 undefined */
  private getKeyboardCallingPaneRect(containerSession: SCBSceneContainerSession): SCBSessionRect | undefined {
    const keyboardSession = SCBKeyboardManager.getInstance().getKeyboardSession();
    if (keyboardSession === undefined || keyboardSession === null) {
      return undefined;
    }
    if (this.isKeyboardHostSession(containerSession.primarySession, keyboardSession)) {
      return containerSession.primarySession?.currRect;
    }
    if (this.isKeyboardHostSession(containerSession.secondarySession, keyboardSession)) {
      return containerSession.secondarySession?.currRect;
    }
    return undefined;
  }

  /** 取触发键盘那一屏的 persistentId，取不到返回 -1 */
  private getKeyboardCallingPaneId(containerSession: SCBSceneContainerSession): number {
    const keyboardSession = SCBKeyboardManager.getInstance().getKeyboardSession();
    if (keyboardSession === undefined || keyboardSession === null) {
      return -1;
    }
    if (this.isKeyboardHostSession(containerSession.primarySession, keyboardSession)) {
      return containerSession.primarySession?.session?.persistentId ?? -1;
    }
    if (this.isKeyboardHostSession(containerSession.secondarySession, keyboardSession)) {
      return containerSession.secondarySession?.session?.persistentId ?? -1;
    }
    return -1;
  }

  private isKeyboardHostSession(session: SCBSceneSession | null, keyboardSession: SCBKeyboardSession): boolean {
    if (session === null || session === undefined) {
      return false;
    }
    const persistentId: number = session.session?.persistentId;
    return persistentId === keyboardSession.getCallingSessionId() ||
      persistentId === keyboardSession.getParentComponentId();
  }

  /** 拖拽中、进出分屏动画中、即将删除、悬浮窗等中途态不做键盘避让 */
  private canAvoidContainerForKeyboard(containerSession: SCBSceneContainerSession): boolean {
    return containerSession !== undefined && containerSession !== null && containerSession.isSplit &&
      !containerSession.isFloat && !containerSession.isPairSplitAnimating && !containerSession.pendingRemove &&
      !containerSession.dividerParam.isDragging() &&
      containerSession.primarySession !== null && containerSession.secondarySession !== null;
  }

  /**
   * 互换分屏 primarySession 与 secondarySession，含 1s 平移动画
   * 互换后两个session各自的尺寸保持不变，仅交换位置
   *
   * @param containerSession 分屏容器
   * @param screenProperty 屏幕属性
   */
  public swapSplitSessions(containerSession: SCBSceneContainerSession,
    screenProperty: SCBScreenProperty): void {
    if (!containerSession?.isSplit || !containerSession.primarySession || !containerSession.secondarySession) {
      log.showError('swapSplitSessions: invalid container or sessions');
      return;
    }
    if (containerSession.isOneStepSplit()) {
      log.showInfo('swapSplitSessions: one step split, skip');
      return;
    }
    if (this.isSwapSplitAnimating) {
      log.showInfo('swapSplitSessions: animating, skip');
      return;
    }

    const dividerParam: SCBDividerParam = containerSession.dividerParam;
    const screenWidthVp: number = px2vp(screenProperty.width);
    const screenHeightVp: number = px2vp(screenProperty.height);

    log.showInfo(`swapSplitSessions: isUpDownSplit=${dividerParam.isUpDownSplit()}, ` +
      `splitOrderIsNotReverse=${dividerParam.splitOrderIsNotReverse}, ` +
      `primSizePct=${dividerParam.primSizePct}, secSizePct=${dividerParam.secSizePct}`);

    this.isSwapSplitAnimating = true;
    dividerParam.primary.isSplitExchange = true;
    dividerParam.secondary.isSplitExchange = true;
    containerSession.primarySession.updateSizeChangeReason(sceneSessionManager.SessionSizeChangeReason.UNDEFINED);
    containerSession.secondarySession.updateSizeChangeReason(sceneSessionManager.SessionSizeChangeReason.UNDEFINED);

    animateTo({
      duration: SWAP_SPLIT_ANIM_DURATION,
      curve: Curve.EaseInOut,
      onFinish: () => {
        this.finishSwapSplitSessions(containerSession, screenProperty);
        this.isSwapSplitAnimating = false;
        this.lastSwapSplitFinishTs = Date.now();
      }
    }, () => {
      dividerParam.reversePrimaryTrans(screenWidthVp, screenHeightVp);
      dividerParam.reverseSecondaryTrans(screenWidthVp, screenHeightVp);
      dividerParam.reverseDividerTrans(screenWidthVp, screenHeightVp);
    });
  }

  private finishSwapSplitSessions(containerSession: SCBSceneContainerSession,
    screenProperty: SCBScreenProperty): void {
    const dividerParam: SCBDividerParam = containerSession.dividerParam;
    const landed: boolean = containerSession.finishSplitSessionSwap(screenProperty);
    dividerParam.primary.isSplitExchange = false;
    dividerParam.secondary.isSplitExchange = false;
    if (!landed) {
      dividerParam.clearDynamicVariable();
      return;
    }
    log.showInfo('swapSplitSessions finished, sessions swapped successfully');
    this.updateActiveSplitComboLayout(containerSession);
  }

  public getCombIcon(sceneContainerSession: SCBSceneContainerSession, isPrimary: boolean): image.PixelMap | null {
    const sceneSession: SCBSceneSession | null =
      isPrimary ? sceneContainerSession.primarySession : sceneContainerSession.secondarySession;
    if (sceneSession) {
      let combIcon: image.PixelMap = IconResourceManager.getInstance().getCachedCombIconSync(
        sceneSession.sceneInfo.bundleName,
        sceneSession.sceneInfo.moduleName,
        sceneSession.sceneInfo.abilityName
      );
      return combIcon;
    }
    return null;
  }
}
