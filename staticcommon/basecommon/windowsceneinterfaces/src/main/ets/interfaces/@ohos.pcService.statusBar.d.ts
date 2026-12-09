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

import image from '@ohos.multimedia.image';
import rpc from '@ohos.rpc';
import Want from '@ohos.app.ability.Want';

/**
 * The desktop status bar .
 * @namespace statusBar
 * @syscap SystemCapability.PCService.StatusBarManager
 * @since 5.0.0(12)
 */
declare namespace statusBar {
  /**
   * The details of the StatusBar item.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 5.0.0(12)
   */
  interface StatusBarItem {
    /**
     * The icon information.
     * @type { StatusBarIcon }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    icons: StatusBarIcon;

    /**
     * Quick operation information in the left-click pop-up window.
     * @type { QuickOperation }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    quickOperation: QuickOperation;

    /**
     * Information about the right-click menu of the icon in the status bar.
     * @type { Array<StatusBarGroupMenu> }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    statusBarGroupMenu?: Array<StatusBarGroupMenu>;

    /**
     * Information displayed on icon hover.
     *
     * @type { ?string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 6.0.2(22)
     */
    hoverTips?: string;
  }

  /**
   *  The app icon in status bar.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 5.0.0(12)
   */
  interface StatusBarIcon {
    /**
     * The icon on a dark background
     * @type { image.PixelMap }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    white: image.PixelMap;

    /**
     * The icon on a light background.
     * @type { image.PixelMap }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    black: image.PixelMap;
  }

  /**
   * The menu group infomation of the icon of status bar.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 5.0.0(12)
   */
  type StatusBarGroupMenu = Array<StatusBarMenuItem>;

  /**
   * The information of single menu item in the status bar.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 5.0.0(12)
   */
  interface StatusBarMenuItem {
    /**
     * The title of the menu item.
     * @type { string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    title: string;
    /**
     * The action information of the menu item.
     * @type { string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    menuAction?: StatusBarMenuAction;
    /**
     * Submenu information.
     * @type { Array<StatusBarSubMenuItem> }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    subMenu?: Array<StatusBarSubMenuItem>;
    /**
     * The unique code of the menu item.
     * @type { ?string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    menuCode?: string;
    /**
     * The display options of the menu item.
     * @type { ?StatusBarMenuItemOptions }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    options?: StatusBarMenuItemOptions;
  }

  /**
   * Menu Item Action.
   * The function of starting ability of the current application is supported currently.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 5.0.0(12)
   */
  interface StatusBarMenuAction {
    /**
     * ability name of application.
     * @type { string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    abilityName: string;
    /**
     * The description of an module name in an want.
     * @syscap SystemCapability.PCService.StatusBarManager
     * @crossplatform
     * @atomicservice
     * @since 5.0.0(12)
     */
    moduleName?: string;
    /**
     * right menu click enable.
     * @type { ?boolean }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    notifyOnly?: boolean;
    /**
     * right menu code.
     * @type { ?string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    menuCode?: string;
  }
  /**
   * The information of submenu item in the statusbar.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 5.0.0(12)
   */
  interface StatusBarSubMenuItem {
    /**
     * The title of the submenu item.
     * @type { string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    subTitle: string;
    /**
     * The action information of the submenu item.
     * @type { string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    menuAction: StatusBarMenuAction;
    /**
     * The unique code of the submenu item.
     * @type { ?string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    menuCode?: string;
    /**
     * The display options of the submenu item.
     * @type { ?StatusBarMenuItemOptions }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    options?: StatusBarMenuItemOptions;
  }

  /**
   * The display options of the menu item.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 7.0.0(26)
   */
  interface StatusBarMenuItemOptions {
    /**
     * The icon of the menu item.
     * @type { ?StatusBarIcon }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    icon?: StatusBarIcon;
    /**
     * Whether the menu item is selected.
     * @type { ?boolean }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    selected?: boolean;
    /**
     * The icon of the menu item when it is selected.
     * @type { ?StatusBarIcon }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    selectedIcon?: StatusBarIcon;
  }

  /**
   * Quick operation information in the left-click pop-up window corresponding to the icon in the status bar.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 5.0.0(12)
   */
  interface QuickOperation {
    /**
     * The title of QuickOperation.
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    title: string;
    /**
     * The height of QuickOperation.
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    height: number;
    /**
     * The Name of the custom UIExtensionAbility
     * @type { ?string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    abilityName?: string;
    /**
     * The description of an module name in an want.
     * @type { ?string }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 5.0.0(12)
     */
    moduleName?: string;
    /**
     * @type { ?boolean }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 6.0.0(20)
     */
    loadingStatus?: boolean;
  }

  /**
   * read statusBarItem from parcel
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @returns { StatusBarItem } The StatusBar Item info.
   */
  function readStatusBarItemFromParcel(data: rpc.MessageSequence): StatusBarItem;

  /**
   * read statusBarIcon from parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @returns { StatusBarItem } The StatusBar Icon.
   */
  function readIconsFromParcel(data: rpc.MessageSequence): StatusBarIcon;

  /**
   * read the array of StatusBarGroupMenu from parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @returns { Array<StatusBarGroupMenu> } The array of StatusBarGroupMenu.
   */
  function readGroupMenuArrayFromParcel(data: rpc.MessageSequence): Array<StatusBarGroupMenu>;

  /**
   * read the calling app instanceKey.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @returns { string } The instanceKey of calling app.
   */
  function readInstanceKeyFromParcel(data: rpc.MessageSequence): string;

  /**
   * read StatusBarMenuItem from parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @returns { StatusBarMenuItem } The StatusBarMenuItem info.
   */
  function readStatusBarMenuItemFromParcel(data: rpc.MessageSequence): StatusBarMenuItem;

  /**
   * read StatusBarSubMenuItem from parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @returns { StatusBarSubMenuItem } The StatusBarSubMenuItem info.
   */
  function readStatusBarSubMenuItemFromParcel(data: rpc.MessageSequence): StatusBarSubMenuItem;

  /**
   * write statusBarItem to parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @param { StatusBarItem } item - The StatusBar Item info.
   */
  function writeStatusBarItemToParcel(data: rpc.MessageSequence, item: StatusBarItem): void;

  /**
   * write statusBar Icons to parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @param { StatusBarIcon } icons - The StatusBar Icon.
   */
  function writeIconsToParcel(data: rpc.MessageSequence, icons: StatusBarIcon): void;

  /**
   * write GroupMenuArray to parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @param { Array<StatusBarGroupMenu> } groupMenu - The array of StatusBarGroupMenu.
   */
  function writeGroupMenuArrayToParcel(data: rpc.MessageSequence, groupMenu: Array<StatusBarGroupMenu>): void;

  /**
   * write StatusBarMenuItem to parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @param { StatusBarMenuItem } menuItem - The StatusBarMenuItem info.
   */
  function writeStatusBarMenuItemToParcel(data: rpc.MessageSequence, menuItem: StatusBarMenuItem): void;

  /**
   * write StatusBarSubMenuItem to parcel. This method is only for 2in1 or pc.
   *
   * @param { rpc.MessageSequence } data - The rpc remote request data.
   * @param { StatusBarSubMenuItem } subMenuItem - The StatusBarSubMenuItem info.
   */
  function writeStatusBarSubMenuItemToParcel(data: rpc.MessageSequence, subMenuItem: StatusBarSubMenuItem): void;

  /**
   * The connect and disconnect callbacks of status bar service.
   * @syscap SystemCapability.PCService.StatusBarManager
   * @since 7.0.0(26)
   */
  interface StatusBarConnectCallbacks {
    /**
     * Called when the target ability is connected.
     * @type { function }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    onConnect(elementName: string, remote: rpc.IRemoteObject): void;
    /**
     * Called when the target ability is disconnected.
     * @type { function }
     * @syscap SystemCapability.PCService.StatusBarManager
     * @since 7.0.0(26)
     */
    onDisconnect(elementName: string): void;
  }

  /**
   * connect ability of the status bar service. This method is only for 2in1 or pc.
   *
   * @param { Want } want - The want of the target ability.
   * @param { StatusBarConnectCallbacks } callbacks - The connect and disconnect callbacks.
   */
  function connectAbility(want: Want, callbacks: StatusBarConnectCallbacks): void;

  /**
   * create tray for app by accessTokenId. This method is only for 2in1 or pc.
   *
   * @param { number } accessTokenId - The accessTokenId of application.
   * @param { string } instanceKey - The instance key of application.
   */
  function createTrayForApp(accessTokenId: number, instanceKey: string): void;

  /**
   * delete tray for app by accessTokenId. This method is only for 2in1 or pc.
   *
   * @param { number } accessTokenId - The accessTokenId of application.
   * @param { string } instanceKey - The instance key of application.
   */
  function deleteTrayForApp(accessTokenId: number, instanceKey: string): void;

  /**
   * create tray manager for status bar. This method is only for 2in1 or pc.
   *
   * @param { Function } callback - When background process is attached to tray, callback is called.
   */
  function createTrayManager(callback: (accessTokenId: number, pid: number, instanceKey: string, isDetached: boolean) => void): void;

  /**
   * delete tray manager. This method is only for 2in1 or pc.
   */
  function deleteTrayManager(): void;

  /**
   * exit processes by pid. This method is only for 2in1 or pc.
   *
   * @param { Array<number> } pids - The array for pid.
   */
  function exitProcesses(pids: Array<number>): void;
}

export default statusBar;