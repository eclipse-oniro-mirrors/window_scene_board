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

import Want from '@ohos.app.ability.Want';
import common from '@ohos.app.ability.common';
import image from '@ohos.multimedia.image';
import util from '@ohos.util';
import { ArrayUtils, LogDomain, LogHelper, CapabilityUtil } from '@ohos/basicutils';
import { PluginAccessInfo, GlobalContext, ViewType, PluginSlot, SettingsUtil } from '@ohos/frameworkwrapper';
import statusBar from '@ohos.pcService.statusBar';
import { PluginProperty } from '../viewdata/PluginProperty';
import { MenuStyle } from '@ohos/plugincomponent/src/main/ets/style/MenuStyle';
import { AppClientNotifier } from '@ohos/statusbarextensionservice';
import { windowMgr } from '@ohos/windowscene';
import { trayPanelMenuVM } from '../viewmodel/TrayPanelMenuVM';
import { StyleConstants } from '@ohos/launchercommon/src/main/ets/constants/StyleConstants';
import { LengthMetrics } from '@kit.ArkUI';
import measure from '@ohos.measure';
import { StatusBarEventId, StatusBarEventManager } from '../manager/StatusBarEventManager';
import { PluginDragEvent } from '../utils/events';

const TAG = 'PcAccessRightMenu';
const log: LogHelper = LogHelper.getLogHelper(LogDomain.SYS_UI, TAG);
const HIAIMGR_BUNDLE_NAME = 'com.ohos.hmmodelfoundation';
const HIAIMGR_EXIT_SETTING_KEY = 'hiaimgrShouldExit'; // 'true': 应用需要退出；应用侧监听，退出时置为 'false'
const COLOR_MODE_DARK = 0;
const MIN_MENU_WIDTH: number = 160;
const MAX_MENU_WIDTH: number = 480;
const MENU_TEXT_MAX_LINES: number = 2;
// 估算宽度时为系统 MenuItem 的内边距、图标间距及字形差异预留的额外宽度，避免文字被省略号截断
const MENU_ITEM_EXTRA_WIDTH: number = 24;
const MENU_ICON_SIZE: number = 24;
const MENU_END_ICON_SIZE: number = 16;
const MENU_ITEM_PADDING_START: number = 12;
const MENU_ITEM_PADDING_END: number = 12;
const MENU_ICON_MARGIN_END: number = 8;
const MENU_END_ICON_MARGIN_START: number = 8;
const MENU_CONTAINER_PADDING: number = 8;

@Component
export struct PcAccessRightMenu {
  @ObjectLink property: PluginProperty;
  menuStyle: MenuStyle = new MenuStyle();
  isTrayPanelMenu: boolean = false;
  @Consume isMenuOpen: boolean;
  @Consume isMenuOpenNotTray: boolean;
  @State menuIconSources: Map<string, string> = new Map<string, string>();

  /**
   * 计算一级菜单宽度：只取一级菜单项标题所需宽度，限制在 [MIN_MENU_WIDTH, MAX_MENU_WIDTH] 之间。
   * 二级菜单标题不参与一级菜单宽度计算，各级标题长度互不影响。
   * 标题超出最大宽度时由菜单项文本换行显示，最多 MENU_TEXT_MAX_LINES 行。
   */
  private calcMenuWidth(): number {
    let maxWidth: number = MIN_MENU_WIDTH;
    const groupMenus: statusBar.StatusBarGroupMenu[] = this.property?.groupMenuInfo ?? [];
    for (const groupMenu of groupMenus) {
      for (const menuItem of groupMenu) {
        const hasSubMenu: boolean = !!(menuItem?.subMenu && menuItem.subMenu.length);
        maxWidth = Math.max(maxWidth, this.calcMenuItemWidth(menuItem?.title,
          !!menuItem?.options?.icon, hasSubMenu || menuItem?.options?.selected === true));
      }
    }
    return Math.min(Math.ceil(maxWidth), MAX_MENU_WIDTH);
  }

  /**
   * 计算单个二级菜单宽度：只取该二级菜单自身标题所需宽度，与一级菜单及其它二级菜单互不影响。
   */
  private calcSubMenuWidth(subMenus: statusBar.StatusBarSubMenuItem[]): number {
    let maxWidth: number = MIN_MENU_WIDTH;
    for (const subMenuItem of subMenus) {
      maxWidth = Math.max(maxWidth, this.calcMenuItemWidth(subMenuItem?.subTitle,
        !!subMenuItem?.options?.icon, subMenuItem?.options?.selected === true));
    }
    return Math.min(Math.ceil(maxWidth), MAX_MENU_WIDTH);
  }

  private calcMenuItemWidth(title?: string, hasStartIcon: boolean = false, hasEndIcon: boolean = false): number {
    const textWidth: number = title ? Math.ceil(px2vp(measure.measureText({
      textContent: title,
      // 与菜单项实际渲染字号保持一致，避免产品主题字号差异导致估算偏小
      fontSize: $r('sys.float.ohos_id_text_size_body1'),
      fontWeight: FontWeight.Medium
    }))) : 0;
    let itemWidth: number = textWidth + MENU_ITEM_PADDING_START + MENU_ITEM_PADDING_END +
      MENU_CONTAINER_PADDING + MENU_ITEM_EXTRA_WIDTH;
    if (hasStartIcon) {
      itemWidth += MENU_ICON_SIZE + MENU_ICON_MARGIN_END;
    }
    if (hasEndIcon) {
      itemWidth += MENU_END_ICON_SIZE + MENU_END_ICON_MARGIN_START;
    }
    return itemWidth;
  }

  @Builder
  subMenu(subMenus: statusBar.StatusBarSubMenuItem[], groupIndex: number, menuIndex: number) {
    Menu() {
      ForEach(subMenus, (subMenuItem: statusBar.StatusBarSubMenuItem, subIndex: number) => {
        // 使用自定义子组件承载标题，使长标题可以换行显示，最多 MENU_TEXT_MAX_LINES 行
        MenuItem() {
          this.menuItemContent(subMenuItem?.subTitle ?? '',
            this.getIconSource(`s:${groupIndex}:${menuIndex}:${subIndex}`) ?? '',
            this.getSubMenuItemEndIcon(subMenuItem, groupIndex, menuIndex, subIndex) ?? '')
        }
          .id(`${TAG}_subRightMenuItem`)
          // 二级菜单项统一由左键点击触发（原先需右键/长按，理解有偏差，现已改为左键）
          .onClick(() => {
            this.onMenuItemClick(subMenuItem.menuAction, subMenuItem.menuCode);
            AppStorage.setOrCreate('isRightMenuOpen', false);
            ContextMenu.close();
          })
      }, (subMenuItem: statusBar.StatusBarSubMenuItem, subIndex: number) =>
        `${JSON.stringify(subMenuItem)}${this.getIconAvailFlag(`s:${groupIndex}:${menuIndex}:${subIndex}`,
          subMenuItem.options?.selected === true)}`)
    }
    .width(this.calcSubMenuWidth(subMenus))
  }

  @Builder
  menuItemContent(title: string, startIcon: string, endIcon: ResourceStr) {
    Row() {
      if (startIcon) {
        Image(startIcon)
          .objectFit(ImageFit.Contain)
          .width(MENU_ICON_SIZE)
          .height(MENU_ICON_SIZE)
          .margin({
            start: LengthMetrics.vp(MENU_ITEM_PADDING_START),
            end: LengthMetrics.vp(MENU_ICON_MARGIN_END)
          })
      }
      Text(title)
        .fontSize($r('sys.float.ohos_id_text_size_body1'))
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
        .maxLines(MENU_TEXT_MAX_LINES)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .wordBreak(WordBreak.BREAK_ALL)
        .layoutWeight(1)
        .margin({ start: startIcon ? LengthMetrics.vp(0) : LengthMetrics.vp(MENU_ITEM_PADDING_START) })
      if (endIcon) {
        Image(endIcon)
          .objectFit(ImageFit.Contain)
          .width(MENU_END_ICON_SIZE)
          .height(MENU_END_ICON_SIZE)
          .margin({ start: LengthMetrics.vp(MENU_END_ICON_MARGIN_START) })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ end: LengthMetrics.vp(MENU_ITEM_PADDING_END) })
    .constraintSize({ minHeight: this.menuStyle.defaultMenuHeight })
  }

  @Builder
  mainMenuItem(item: statusBar.StatusBarMenuItem, groupIndex: number, index: number) {
    if (item.subMenu && item.subMenu.length) {
      // 含二级菜单：仅左键点击，由系统 MenuItem 的 builder 能力展开子菜单
      MenuItem({
        content: item.title,
        startIcon: this.getIconSource(`m:${groupIndex}:${index}`),
        endIcon: this.getMenuItemEndIcon(item, groupIndex, index),
        builder: (): void => this.subMenu(item.subMenu as statusBar.StatusBarSubMenuItem[], groupIndex, index),
      })
        .id(`${TAG}_RightMenuItem`)
        .height(this.menuStyle.defaultMenuHeight)
        .margin({
          top: index === 0 ? 0 : this.menuStyle.menuTopMargin,
        })
    } else {
      // 无二级菜单：仅左键单击，拉起窗口并触发应用注册的点击事件
      MenuItem() {
        this.menuItemContent(item.title, this.getIconSource(`m:${groupIndex}:${index}`) ?? '',
          this.getMenuItemEndIcon(item, groupIndex, index) ?? '')
      }
        .id(`${TAG}_RightMenuItem`)
        .selected(item.options?.selected === true)
        .margin({
          top: index === 0 ? 0 : this.menuStyle.menuTopMargin,
        })
        .onClick(() => {
          this.onMenuItemClick(item.menuAction, item.menuCode);
          AppStorage.setOrCreate('isRightMenuOpen', false);
          ContextMenu.close();
          windowMgr.hideWindowWithAnim(PluginSlot.SLOT_STATUS_TRAY_PANEL);
        })
    }
  }

  @Builder
  groupMenu(menuData: statusBar.StatusBarGroupMenu, groupIndex: number) {
    if (!ArrayUtils.isEmpty(menuData)) {
      MenuItemGroup() {
        ForEach(menuData, (item: statusBar.StatusBarMenuItem, index: number) => {
          this.mainMenuItem(item, groupIndex, index)
        }, (item: statusBar.StatusBarMenuItem, index: number) =>
          `${JSON.stringify(item)}${this.getIconAvailFlag(`m:${groupIndex}:${index}`,
            item.options?.selected === true)}`)
      }
      .margin({
        bottom: StyleConstants.MENU_MARGIN
      })

      Divider()
        .vertical(false)
        .color($r('sys.color.ohos_id_color_list_separator'))
        .strokeWidth('1px')
        .margin({
          left: StyleConstants.DEFAULT_12,
          right: StyleConstants.DEFAULT_12,
          bottom: StyleConstants.MENU_MARGIN
        })
    }
  }

  build() {
    Menu() {
      if (!ArrayUtils.isEmpty(this.property.groupMenuInfo)) {
        ForEach(this.property.groupMenuInfo, (menuData: statusBar.StatusBarGroupMenu, groupIndex: number) => {
          this.groupMenu(menuData, groupIndex)
        })
      }
      MenuItemGroup() {
        MenuItem({
          content: this.menuStyle.exitItemText,
        })
          .onClick(() => {
            this.onExitMenuClick();
          })
          .id(`${TAG}_RightMenuExitItem`)
          .height(this.menuStyle.defaultMenuHeight)
      }
    }
    .menuItemGroupDivider({
      strokeWidth: new LengthMetrics(0)
    })
    .onDisAppear(() => {
      log.showInfo(`PcAccessRightMenu onDisAppear`);
    })
    .padding({
      left: this.menuStyle.menuContainerLeftPadding,
      right: this.menuStyle.menuContainerRightPadding,
      top: this.menuStyle.menuContainerTopPadding,
      bottom: this.menuStyle.menuContainerBottomPadding,
    })
    .width(this.calcMenuWidth())
    .constraintSize({ maxWidth: MAX_MENU_WIDTH })
    .borderRadius(this.menuStyle.menuContainerRadius)
  }

  private async prepareMenuIcons(): Promise<void> {
    const groupMenus: statusBar.StatusBarGroupMenu[] = this.property.groupMenuInfo ?? [];
    const iconSources: Map<string, string> = new Map<string, string>();
    for (let groupIndex = 0; groupIndex < groupMenus.length; groupIndex++) {
      const groupMenu: statusBar.StatusBarGroupMenu = groupMenus[groupIndex];
      for (let index = 0; index < groupMenu.length; index++) {
        const menuItem: statusBar.StatusBarMenuItem = groupMenu[index];
        await this.packStatusBarIcon(iconSources, `m:${groupIndex}:${index}`, menuItem.options?.icon);
        await this.packStatusBarIcon(iconSources, `m:${groupIndex}:${index}:s`, menuItem.options?.selectedIcon);
        const subMenus: statusBar.StatusBarSubMenuItem[] = menuItem.subMenu ?? [];
        for (let subIndex = 0; subIndex < subMenus.length; subIndex++) {
          const subMenuItem: statusBar.StatusBarSubMenuItem = subMenus[subIndex];
          await this.packStatusBarIcon(iconSources, `s:${groupIndex}:${index}:${subIndex}`,
            subMenuItem.options?.icon);
          await this.packStatusBarIcon(iconSources, `s:${groupIndex}:${index}:${subIndex}:s`,
            subMenuItem.options?.selectedIcon);
        }
      }
    }
    this.menuIconSources = iconSources;
  }

  private async packStatusBarIcon(iconSources: Map<string, string>, key: string,
    icons?: statusBar.StatusBarIcon): Promise<void> {
    if (!icons) {
      return;
    }
    try {
      if (icons.white) {
        iconSources.set(`${key}:w`, await this.pixelMapToBase64(icons.white));
      }
      if (icons.black) {
        iconSources.set(`${key}:b`, await this.pixelMapToBase64(icons.black));
      }
    } catch (error) {
      log.showError(`packStatusBarIcon failed, key: ${key}, error: ${JSON.stringify(error)}`);
    }
  }

  private async pixelMapToBase64(pixelMap: image.PixelMap): Promise<string> {
    const imagePacker: image.ImagePacker = image.createImagePacker();
    try {
      const packOption: image.PackingOption = { format: 'image/png', quality: 100 };
      const buffer: ArrayBuffer = await imagePacker.packToData(pixelMap, packOption);
      const base64Helper: util.Base64Helper = new util.Base64Helper();
      return `data:image/png;base64,${base64Helper.encodeToStringSync(new Uint8Array(buffer))}`;
    } finally {
      imagePacker.release();
    }
  }

  private getIconSource(key: string): string | undefined {
    const colorSuffix: string =
      (GlobalContext.getContext().config.colorMode as number) === COLOR_MODE_DARK ? 'w' : 'b';
    return this.menuIconSources.get(`${key}:${colorSuffix}`);
  }

  // 图标可用性参与 ForEach 键值：图标 base64 异步就绪后键值变化，触发菜单项重建以补显图标
  private getIconAvailFlag(startIconKey: string, isSelected: boolean): string {
    const startFlag: string = this.getIconSource(startIconKey) ? '1' : '0';
    const selectedFlag: string = isSelected && this.getIconSource(`${startIconKey}:s`) ? '1' : '0';
    return `${startFlag}${selectedFlag}`;
  }

  private getMenuItemEndIcon(item: statusBar.StatusBarMenuItem, groupIndex: number, index: number): ResourceStr | undefined {
    // 一级菜单包含二级菜单时，selected 与 selectedIcon 不生效，只显示子菜单箭头
    if (item.subMenu && item.subMenu.length > 0) {
      return $r('sys.media.ohos_ic_public_arrow_right');
    }
    if (item.options?.selected !== true) {
      return undefined;
    }
    // 未配置 selectedIcon 时按契约显示默认选中图标
    return this.getIconSource(`m:${groupIndex}:${index}:s`) ?? $r('sys.media.ohos_ic_public_ok');
  }

  private getSubMenuItemEndIcon(subMenuItem: statusBar.StatusBarSubMenuItem, groupIndex: number,
    menuIndex: number, subIndex: number): ResourceStr | undefined {
    if (subMenuItem.options?.selected !== true) {
      return undefined;
    }
    // 未配置 selectedIcon 时按契约显示默认选中图标
    return this.getIconSource(`s:${groupIndex}:${menuIndex}:${subIndex}:s`) ?? $r('sys.media.ohos_ic_public_ok');
  }

  private onMenuClick(menuAction?: statusBar.StatusBarMenuAction): void {
    if (!menuAction) {
      return;
    }
    try {
      const pluginSlot = this.property.getSlot();
      const bundleName = this.property.pluginInfo?.pluginParseInfo?.bundleName ?? '';
      log.showInfo(`onMenuClick bundleName: ${bundleName} pluginSlot ${pluginSlot},
        abilityName: ${menuAction.abilityName}, notifyOnly: ${menuAction.notifyOnly}`);

      let want: Want = {
        bundleName: bundleName,
        abilityName: menuAction.abilityName,
        moduleName: menuAction.moduleName,
      };
      let context = getContext(this) as common.UIAbilityContext;
      context.startAbility(want);
      log.showInfo(`explicit start ability succeed`);
    } catch (error) {
      log.showError(`explicit start ability failed with ${error.code}`);
    }
  }

  // 左键单击统一处理：拉起应用窗口，并触发应用注册的菜单点击事件
  private onMenuItemClick(menuAction?: statusBar.StatusBarMenuAction, itemMenuCode?: string): void {
    if (!menuAction) {
      return;
    }
    // 拉起应用窗口
    if (menuAction.abilityName) {
      this.onMenuClick(menuAction);
    }
    // 触发应用注册的菜单点击事件
    this.notifyMenuClicked(menuAction, itemMenuCode);
  }

  private notifyMenuClicked(menuAction?: statusBar.StatusBarMenuAction, itemMenuCode?: string): void {
    if (!menuAction?.notifyOnly) {
      log.showInfo(`notifyMenuClicked skipped, notifyOnly is not enabled`);
      return;
    }
    // 菜单项上的 menuCode 优先级高于 menuAction.menuCode
    const menuCode: string = itemMenuCode && itemMenuCode !== '' ? itemMenuCode : (menuAction?.menuCode ?? '');
    if (menuCode === '') {
      log.showWarn(`notifyMenuClicked skipped, menuCode is empty`);
      return;
    }
    const pluginSlot = this.property.getSlot();
    log.showInfo(`notifyMenuClicked pluginSlot: ${pluginSlot}, menuCode: ${menuCode}`);
    AppClientNotifier.getInstance().notifyClientMenuClicked(pluginSlot, menuCode);
  }

  private onExitMenuClick(): void {
    log.showInfo(`${TAG}: exit is clicked`);
    if (this.property.pluginInfo?.pluginParseInfo?.isAccessPlugin) {
      let accessPluginInfo = this.property.pluginInfo as PluginAccessInfo;
      let exitPidArray: number[] = [];
      exitPidArray.push(...Array.from(accessPluginInfo.pids));
      exitPidArray.push(...Array.from(accessPluginInfo.attachPids));
      CapabilityUtil.isStatusBarAvailable() && statusBar.exitProcesses(exitPidArray);
      this.dealHiaimgrExit();
    }
    ContextMenu.close();
  }

  // AI模型管家监听 HIAIMGR_EXIT_SETTING_KEY 值变化主动退出应用
  private dealHiaimgrExit(): void {
    let bundleName: string = this.property.pluginInfo?.pluginParseInfo.bundleName ?? '';
    if (bundleName === HIAIMGR_BUNDLE_NAME) {
      let isSuccess = SettingsUtil.setSecureValue(HIAIMGR_EXIT_SETTING_KEY, 'true');
      log.showInfo(`isSuccess: ${isSuccess}`);
    }
  }

  aboutToAppear() {
    log.showInfo(`${TAG} ${this.property.getSlot()} Right-click menu aboutToAppear.`);
    StatusBarEventManager.getInstance().onSpecial(TAG, StatusBarEventId.PLUGIN_DRAG_EVENT, this.onPluginDragEvent);
    log.showInfo(`${TAG} menuWidth: ${this.calcMenuWidth()}, density: ${px2vp(1)}`);
    this.prepareMenuIcons();
  }

  aboutToDisappear(): void {
    log.showInfo(`${TAG} ${this.property.getSlot()} Right-click menu aboutToDisappear.`);
    StatusBarEventManager.getInstance().offSpecial(TAG, StatusBarEventId.PLUGIN_DRAG_EVENT, this.onPluginDragEvent);
  }

  onPluginDragEvent = (pluginDragEvent: PluginDragEvent) => {
    log.showInfo(`plugin drag event :${JSON.stringify(pluginDragEvent)}`);
    // 非长按access图标呼出右键菜单后拖拽不处理，避免多次处理右键菜单关闭事件
    if (!pluginDragEvent.isAccessPlugin || pluginDragEvent.slot !== this.property.getSlot()) {
      return;
    }
    if (!this.isTrayPanelMenu) {
      this.isMenuOpenNotTray = false;
    }
    this.isMenuOpen = false;
  }
}