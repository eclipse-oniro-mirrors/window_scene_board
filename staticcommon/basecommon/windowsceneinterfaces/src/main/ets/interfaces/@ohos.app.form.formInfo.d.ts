/*
 * Copyright (c) 2022-2026 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License"),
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
/**
 * @file formInfo
 * @kit FormKit
 */
import Want from './@ohos.app.ability.Want';
/**
 * The **formInfo** module provides types and enums related to the widget information and state.
 *
 * > **NOTE**
 *
 * > - This topic describes only system APIs provided by the module. For details about its public APIs, see
 * > [@ohos.app.form.formInfo (formInfo)]{@link @ohos.app.form.formInfo:formInfo}.
 *
 * @syscap SystemCapability.Ability.Form
 * @atomicservice [since 11]
 * @since 9
 */
declare namespace formInfo {
    /**
     * Provides information about a form.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     */
    interface FormInfo {
        /**
         * Obtains the bundle name of the application to which this form belongs.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        bundleName: string;
        /**
         * Obtains the name of the application module to which this form belongs.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        moduleName: string;
        /**
         * Obtains the class name of the ability to which this form belongs.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        abilityName: string;
        /**
         * Obtains the name of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        name: string;
        /**
         * Obtains the display name of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 11
         */
        displayName: string;
        /**
         * Obtains the displayName resource id of this form.
         * The value must be a positive integer.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 11
         */
        displayNameId: number;
        /**
         * Obtains the description of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        description: string;
        /**
         * Obtains the description id of this form.
         * The value must be a positive integer.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 10
         */
        descriptionId: number;
        /**
         * Obtains the type of this form. Currently, JS forms are supported.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        type: FormType;
        /**
         * Obtains the JS component name of this JS form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        jsComponentName: string;
        /**
         * Obtains the color mode of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         * @deprecated since 20
         */
        colorMode: ColorMode;
        /**
         * Checks whether this form is a default form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        isDefault: boolean;
        /**
         * Obtains the updateEnabled.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        updateEnabled: boolean;
        /**
         * Obtains whether notify visible of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        formVisibleNotify: boolean;
        /**
         * Obtains the scheduledUpdateTime.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        scheduledUpdateTime: string;
        /**
         * Obtains the form config ability about this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        formConfigAbility: string;
        /**
         * Obtains the updateDuration.
         * The value must be an integer within [0,336].
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        updateDuration: number;
        /**
         * Obtains the default grid style of this form.
         * The value must be a positive integer, refer to {@link formInfo.FormDimension}.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        defaultDimension: number;
        /**
         * Obtains the grid styles supported by this form.
         * The minimum length is 1, refer to {@link formInfo.FormDimension}.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        supportDimensions: Array<number>;
        /**
         * Obtains the custom data defined in this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        customizeData: Record<string, string>;
        /**
         * Obtains whether this form is a dynamic form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 10
         */
        isDynamic: boolean;
        /**
         * Indicates whether the form can be set as a transparent background
         *
         * @default false
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 11
         */
        transparencyEnabled: boolean;
        /**
         * Obtains the shape supported by this form.
         * The minimum length is 1, refer to {@link formInfo.FormShape}.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 12
         */
        supportedShapes: Array<number>;
        /**
         * Indicates the form previewImage IDs map corresponds to the \"supportDimensions\". The maximum length is +∞,
         * positive
         * integer.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @atomicservice
         * @since 18
         */
        readonly previewImages?: Array<number>;
        /**
         * Indicates whether the form uses a blur background provided by the form host.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 18
         */
        readonly enableBlurBackground?: boolean;
        /**
         * Obtains the rendering mode of the form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 18
         */
        readonly renderingMode?: RenderingMode;
        /**
         * Obtains the resizable of the form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        readonly resizable?: boolean;
        /**
         * Obtains the group id of the form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        readonly groupId?: string;
        /**
         * Indicates the fun interaction form params
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        readonly funInteractionParams?: FunInteractionParams;
        /**
         * Indicates the scene animation form params
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        readonly sceneAnimationParams?: SceneAnimationParams;
        /**
         * Obtains whether the form is template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 23
         */
        readonly isTemplateForm?: boolean;
        /**
         * Obtains whether the form supports standby.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        readonly isStandbySupported?: boolean;
        /**
         * Obtains whether the form is adapted for standby.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        readonly isStandbyAdapted?: boolean;
        /**
         * Obtains whether the form is privacy sensitive.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        readonly isPrivacySensitive?: boolean;
        /**
         * Obtains whether the font scaling factor follows system settings.
         * <br>Default value:The default value is true.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        isFontScaleFollowSystem?: boolean;
        /**
         * Indicates whether the form enable refresh upon switching between light and dark modes.
         * Default value: The default value is false.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 26.1.0
         */
        readonly isColorModeRefreshEnabled?: boolean;
        /**
         * Obtains whether the form enable tint color.
         * Default value: false.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.1.0
         */
        readonly enableTint?: boolean;
    }
    /**
     * Enumerates the rendering modes supported by the widget.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @since 18
     */
    enum RenderingMode {
        /**
         * Auto mode.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 18
         */
        AUTO_COLOR = 0,
        /**
         * Full-color mode.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 18
         */
        FULL_COLOR = 1,
        /**
         * Single-color mode.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 18
         */
        SINGLE_COLOR = 2
    }
    /**
     * Type of form.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     */
    enum FormType {
        /**
         * JS form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        JS = 1,
        /**
         * eTS form.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        eTS = 2
    }
    /**
     * Color mode.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     * @deprecated since 20
     */
    enum ColorMode {
        /**
         * Automatic mode.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         * @deprecated since 20
         */
        MODE_AUTO = -1,
        /**
         * Dark mode.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         * @deprecated since 20
         */
        MODE_DARK = 0,
        /**
         * Light mode.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         * @deprecated since 20
         */
        MODE_LIGHT = 1
    }
    /**
     * Provides state information about a form.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     */
    interface FormStateInfo {
        /**
         * Obtains the form state.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        formState: FormState;
        /**
         * Obtains the want form .
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        want: Want;
    }
    /**
     * Provides state about a form.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     */
    enum FormState {
        /**
         * Indicates that the form status is unknown due to an internal error.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        UNKNOWN = -1,
        /**
         * Indicates that the form is in the default state.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        DEFAULT = 0,
        /**
         * Indicates that the form is ready.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        READY = 1
    }
    /**
     * Form update reason.
     *
     * @syscap SystemCapability.Ability.Form
     * @stagemodelonly
     * @atomicservice
     * @since 24
     */
    enum FormUpdateReason {
        /**
         * The reason for the form update is unknown.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 24
         */
        UNKNOWN = -1,
        /**
         * The reason for the form update is node reuse.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 24
         */
        FORM_NODE_REUSE = 0
    }
    /**
     * Enumerates widget parameters.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     */
    enum FormParam {
        /**
         * Indicates the key specifying the ID of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       IDENTITY_KEY: "119476135"
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        IDENTITY_KEY = "ohos.extra.param.key.form_identity",
        /**
         * Indicates the key specifying the grid style of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       DIMENSION_KEY: FormDimension.Dimension_1_2
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        DIMENSION_KEY = "ohos.extra.param.key.form_dimension",
        /**
         * Indicates the key specifying the name of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       NAME_KEY: "formName"
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        NAME_KEY = "ohos.extra.param.key.form_name",
        /**
         * Indicates the key specifying the name of the module to which the form to be obtained belongs, which is
         * represented as
         * want: {
         *   "parameters": {
         *       MODULE_NAME_KEY: "formEntry"
         *    }
         * }.
         * This constant is mandatory.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        MODULE_NAME_KEY = "ohos.extra.param.key.module_name",
        /**
         * Indicates the key specifying the width of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       WIDTH_KEY: 800
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        WIDTH_KEY = "ohos.extra.param.key.form_width",
        /**
         * Indicates the key specifying the height of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       HEIGHT_KEY: 400
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        HEIGHT_KEY = "ohos.extra.param.key.form_height",
        /**
         * Indicates the key specifying whether a form is temporary, which is represented as
         * want: {
         *   "parameters": {
         *       TEMPORARY_KEY: true
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        TEMPORARY_KEY = "ohos.extra.param.key.form_temporary",
        /**
         * Indicates the key specifying the name of the bundle to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       BUNDLE_NAME_KEY: "bundleName"
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        BUNDLE_NAME_KEY = "ohos.extra.param.key.bundle_name",
        /**
         * Indicates the key specifying the name of the ability to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       ABILITY_NAME_KEY: "abilityName"
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        ABILITY_NAME_KEY = "ohos.extra.param.key.ability_name",
        /**
         * Theme ID.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 12
         */
        THEME_KEY = 'ohos.extra.param.key.form_is_theme',
        /**
         * Device ID.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 9
         */
        DEVICE_ID_KEY = "ohos.extra.param.key.device_id",
        /**
         * Indicates the key specifying the launch reason of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       LAUNCH_REASON_KEY: LaunchReason.FORM_DEFAULT
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 10
         */
        LAUNCH_REASON_KEY = "ohos.extra.param.key.form_launch_reason",
        /**
         * Indicates the key specifying the custom data of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       PARAM_FORM_CUSTOMIZE_KEY: {
         *          "key": "userData"
         *       }
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 10
         */
        PARAM_FORM_CUSTOMIZE_KEY = "ohos.extra.param.key.form_customize",
        /**
         * Indicates the key specifying the form location, which is represented as
         * want: {
         *   "parameters": {
         *       FORM_LOCATION_KEY: FormLocation.DESKTOP
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @since 12
         */
        FORM_LOCATION_KEY = 'ohos.extra.param.key.form_location',
        /**
         * Indicates the key specifying the form rendering mode, which is represented as
         * want: {
         *   "parameters": {
         *       FORM_RENDERING_MODE_KEY: FormRenderingMode.SINGLE_COLOR
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 12]
         * @since 11
         */
        FORM_RENDERING_MODE_KEY = 'ohos.extra.param.key.form_rendering_mode',
        /**
         * Indicates the key specifying the inverse of the host background color, which is represented as
         * want: {
         *   "parameters": {
         *       HOST_BG_INVERSE_COLOR_KEY: "#FF000000"
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 12
         */
        HOST_BG_INVERSE_COLOR_KEY = 'ohos.extra.param.key.host_bg_inverse_color',
        /**
         * Indicates the key specifying the user granted permission name, which is represented as
         * want: {
         *   "parameters": {
         *       FORM_PERMISSION_NAME_KEY: "permissionName"
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 12
         */
        FORM_PERMISSION_NAME_KEY = 'ohos.extra.param.key.permission_name',
        /**
         * Indicates the key specifying whether the user granted, which is represented as
         * want: {
         *   "parameters": {
         *       FORM_PERMISSION_GRANTED_KEY: true
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 12
         */
        FORM_PERMISSION_GRANTED_KEY = 'ohos.extra.param.key.permission_granted',
        /**
         * Indicates the key specifying the original form id, used in conjunction with LaunchReason.FORM_SIZE_CHANGE.
         * which is represented as
         * want: {
         *   "parameters": {
         *       ORIGINAL_FORM_KEY: "119476135"
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        ORIGINAL_FORM_KEY = 'ohos.extra.param.key.original_form_id',
        /**
         * Indicates the key specifying the edit form id, used in conjunction with LaunchReason.FORM_EDIT_PREVIEW.
         * which is represented as
         * want: {
         *   "parameters": {
         *       EDIT_FORM_KEY: "119476135"
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 22
         */
        EDIT_FORM_KEY = 'ohos.extra.param.key.edit_form_id',
        /**
         * Whether to display only a specified widget on the widget management page.
         *
         * - **true**: Only one specified widget is displayed.
         * - **false**: All widgets are displayed.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 23
         */
        FORM_MANAGER_SHOW_SINGLE_FORM = 'ohos.extra.param.key.form_manager_show_single_form',
        /**
         * Template widget ID.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 23
         */
        TEMPLATE_FORM_DETAIL_ID = 'ohos.extra.param.key.template_form_detail_id',
        /**
         * Template widget data.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 23
         */
        TEMPLATE_FORM_DATA = 'ohos.extra.param.key.template_form_data',
        /**
         * Display name of a template widget.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 23
         */
        TEMPLATE_FORM_DISPLAY_NAME = 'ohos.extra.param.key.template_form_display_name',
        /**
         * Template widget description.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 23
         */
        TEMPLATE_FORM_DESCRIPTION = 'ohos.extra.param.key.template_form_description',
        /**
         * Indicates the key specifying the reason for the form update.
         * which is represented as
         * want: {
         *   "parameters": {
         *       UPDATE_FORM_REASON_KEY: FormUpdateReason.FORM_NODE_REUSE
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 24
         */
        UPDATE_FORM_REASON_KEY = 'ohos.extra.param.key.update_form_reason',
        /**
         * Indicates the key specifying font size scale of the form.
         * which is represented as
         * want: {
         *   "parameters": {
         *       FORM_FONT_SIZE_SCALE_KEY: 1.0
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        FORM_FONT_SIZE_SCALE_KEY = 'ohos.extra.param.key.form_font_size_scale',
        /**
         * Indicates the key specifying font weight scale of the form.
         * which is represented as
         * want: {
         *   "parameters": {
         *       FORM_FONT_WEIGHT_SCALE_KEY: 1.0
         *    }
         * }
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        FORM_FONT_WEIGHT_SCALE_KEY = 'ohos.extra.param.key.form_font_weight_scale',
        /**
         * Indicates the key specifying the color mode of the form edit ability,
         * which is represented as
         * want: {
         *   "parameters": {
         *       FORM_EDIT_COLOR_MODE_KEY: -1
         *    }
         * }
         * Value: -1 for automatic, 0 for dark mode, 1 for light mode.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.1.0
         */
        FORM_EDIT_COLOR_MODE_KEY = 'ohos.extra.param.key.form_edit_color_mode',
        /**
         * Indicates that the agent reminds you to refresh the data when the card is refreshed.
         * The value of this parameter is
         * want: {
         *   "parameters":{
         *      HAS_REMINDER_AGENT_REFRESH_DATA_KEY: true
         *    }
         * }.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 26.1.0
         */
        HAS_REMINDER_AGENT_REFRESH_DATA_KEY = 'ohos.extra.param.key.has_reminder_agent_refresh_data',
        // SceneBoard compat: 以下两个 FormParam 键在 SDK 26.1.0 中缺失
        /**
         * Indicates the key specifying the width(vp) of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       FORM_WIDTH_VP_KEY: 400vp
         *    }
         * }
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        FORM_WIDTH_VP_KEY = 'ohos.extra.param.key.form_width_vp',
        /**
         * Indicates the key specifying the height(vp) of the form to be obtained, which is represented as
         * want: {
         *   "parameters": {
         *       FORM_HEIGHT_VP_KEY: 400vp
         *    }
         * }
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        FORM_HEIGHT_VP_KEY = 'ohos.extra.param.key.form_height_vp',
    }
    /**
     * The optional options used as filters to ask
     * getFormsInfo to return formInfos from only forms that match the options.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     */
    interface FormInfoFilter {
        /**
         * optional bundleName that used to ask getFormsInfo to return
         * form infos with the same bundleName.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 12
         */
        bundleName?: string;
        /**
         * optional moduleName that used to ask getFormsInfo to return
         * form infos with the same moduleName.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        moduleName?: string;
        /**
         * optional supportedDimensions that used to ask getFormsInfo to return
         * form infos with the same supportedDimensions.
         * The minimum length is 1, refer to {@link formInfo.FormDimension}.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 12
         */
        supportedDimensions?: Array<number>;
        /**
         * optional supportedShapes that used to ask getFormsInfo to return
         * form infos with the same supportedShapes.
         * The minimum length is 1, Refer to {@link formInfo.FormShape}.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 12
         */
        supportedShapes?: Array<number>;
    }
    /**
     * Defines the FormDimension enum.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     */
    enum FormDimension {
        /**
         * 1 x 2 form
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        Dimension_1_2 = 1,
        /**
         * 2 x 2 form
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        Dimension_2_2 = 2,
        /**
         * 2 x 4 form
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        Dimension_2_4 = 3,
        /**
         * 4 x 4 form
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        Dimension_4_4 = 4,
        /**
         * 2 x 1 form
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         * @deprecated since 20
         */
        Dimension_2_1 = 5,
        /**
         * 1 x 1 form
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 11
         */
        DIMENSION_1_1 = 6,
        /**
         * 6 x 4 form
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 12
         */
        DIMENSION_6_4 = 7,
        /**
         * 2 x 3 form used for wearable devices
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 18
         */
        DIMENSION_2_3 = 8,
        /**
         * 3 x 3 form used for wearable devices
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 18
         */
        DIMENSION_3_3 = 9,
        /**
         * 2 x 1 card.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 26.1.0
         */
        DIMENSION_2_1 = 10,
        /**
         * 4 x 2 cards.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 26.1.0
         */
        DIMENSION_4_2 = 11
    }
    /**
     * Defines the FormShape enum.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice
     * @since 12
     */
    enum FormShape {
        /**
         * The rect shape.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 12
         */
        RECT = 1,
        /**
         * The circle shape.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 12
         */
        CIRCLE = 2
    }
    /**
     * The visibility of a form.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 9
     */
    enum VisibilityType {
        /**
         * Indicates the type of the form type is unknown.
         * Often used as a condition variable in function OnVisibilityChange to specify actions only on forms that are
         * changing to unknown.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 10
         */
        UNKNOWN = 0,
        /**
         * Indicates the type of the form is visible.
         * Often used as a condition variable in function OnVisibilityChange to specify actions only on forms that are
         * changing to visible.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        FORM_VISIBLE = 1,
        /**
         * Indicates the type of the form is invisible.
         * Often used as a condition variable in function OnVisibilityChange to specify actions only on forms that are
         * changing to invisible.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 9
         */
        FORM_INVISIBLE = 2
    }
    /**
     * Indicates the launch reason of a form.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice [since 11]
     * @since 10
     */
    enum LaunchReason {
        /**
         * Indicates the launch reason of a form is default.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 10
         */
        FORM_DEFAULT = 1,
        /**
         * Indicates the launch reason of a form is share.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice [since 11]
         * @since 10
         */
        FORM_SHARE = 2,
        /**
         * Indicates the launch reason of a form is change size.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        FORM_SIZE_CHANGE = 3
    }
    /**
     * The result of publish form.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 12
     */
    interface PublishFormResult {
        /**
         * The error code.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 12
         */
        code: PublishFormErrorCode;
        /**
         * The message.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 12
         */
        message: string;
    }
    /**
     * Enumerates the result codes that may be used for the operation of adding a widget to the home screen.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 12
     */
    enum PublishFormErrorCode {
        /**
         * The widget is added to the home screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 12
         */
        SUCCESS = 0,
        /**
         * There is no space for adding widgets.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 12
         */
        NO_SPACE = 1,
        /**
         * Parameter check fails.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 12
         */
        PARAM_ERROR = 2,
        /**
         * An internal error occurs during widget processing.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 12
         */
        INTERNAL_ERROR = 3,
        /**
         * Indicates that the host does not support the form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        NOT_SUPPORT = 4,
        /**
         * Indicates that the number of forms added to the host exceeds the upper limit.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        HOST_FORM_LIMIT = 5
    }
    /**
     * Information about a running form.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 10
     */
    interface FormProviderFilter {
        /**
         * Obtains the bundle name of the provider application.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 10
         */
        bundleName: string;
        /**
         * Obtains the form name of the provider application form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 10
         */
        formName?: string;
        /**
         * Obtains the module name of the provider application module.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 10
         */
        moduleName?: string;
        /**
         * Obtains the ability name of the provider application module.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 10
         */
        abilityName?: string;
        /**
         * Indicates whether to include unused form.
         *
         * @default false
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 11
         */
        isUnusedIncluded?: boolean;
    }
    /**
     * The class of a running form information.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi [since 10 - 19]
     * @publicapi [since 20]
     * @atomicservice [since 20]
     * @since 10
     */
    interface RunningFormInfo {
        /**
         * Obtains the id of the this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 10 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 10
         */
        readonly formId: string;
        /**
         * Obtains the bundle name of the application to which this form belongs.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 10 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 10
         */
        readonly bundleName: string;
        /**
         * Obtains the bundle name of the form host application.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 10
         */
        readonly hostBundleName: string;
        /**
         * The location of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 12 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 12
         */
        readonly formLocation: FormLocation;
        /**
         * Obtains the visibility of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 10
         */
        readonly visibilityType: VisibilityType;
        /**
         * Obtains the name of the application module to which this form belongs.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 10 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 10
         */
        readonly moduleName: string;
        /**
         * Obtains the class name of the ability to which this form belongs.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 10 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 10
         */
        readonly abilityName: string;
        /**
         * Obtains the name of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 10 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 10
         */
        readonly formName: string;
        /**
         * Obtains the grid style of this form.
         * The value must be a positive integer, refer to {@link formInfo.FormDimension}.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 10 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 10
         */
        readonly dimension: number;
        /**
         * Obtains the stage of form use.
         *
         * @default FormUsageState.USED
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 11
         */
        readonly formUsageState: FormUsageState;
        /**
         * Obtains the description of this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 11
         */
        readonly formDescription: string;
        /**
         * Obtains the extra data of the this form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 12
         */
        readonly extraData?: Record<string, Object>;
        /**
         * Indicates whether the form enable refresh upon switching between light and dark modes.
         * Default value: The default value is false.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 26.1.0
         */
        readonly isColorModeRefreshEnabled?: boolean;
    }
    /**
     * Enumerates the usage statuses of a widget.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @since 11
     */
    enum FormUsageState {
        /**
         * The widget is in use.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 11
         */
        USED = 0,
        /**
         * The widget is not in use.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 11
         */
        UNUSED = 1
    }
    /**
     * Enumerates the widget locations.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi [since 12 - 19]
     * @publicapi [since 20]
     * @atomicservice [since 20]
     * @since 12
     */
    enum FormLocation {
        /**
         * The widget is not located in any of the following defined positions.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 12
         */
        OTHER = -1,
        /**
         * The widget is located on the home screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 12 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 12
         */
        DESKTOP = 0,
        /**
         * The widget is located in the widget center of the home screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 12 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 12
         */
        FORM_CENTER = 1,
        /**
         * The widget is located in the widget manager of the home screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 12 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 12
         */
        FORM_MANAGER = 2,
        /**
         * The widget is located on the minus 1 screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 12 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 12
         */
        NEGATIVE_SCREEN = 3,
        /**
         * The widget is located in the service panel of the minus 1 screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 12
         */
        FORM_CENTER_NEGATIVE_SCREEN = 4,
        /**
         * The widget is located in the widget manager of the minus 1 screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 12
         */
        FORM_MANAGER_NEGATIVE_SCREEN = 5,
        /**
         * The widget is located on the locked screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 12 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 12
         */
        SCREEN_LOCK = 6,
        /**
         * The widget is located in the area of AI Suggestions.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi [since 12 - 19]
         * @publicapi [since 20]
         * @atomicservice [since 20]
         * @since 12
         */
        AI_SUGGESTION = 7,
        /**
         * The widget is located on landscape standby screen.
         *
         * @syscap SystemCapability.Ability.Form
         * @stagemodelonly
         * @atomicservice
         * @since 23
         */
        STANDBY = 8
    }
    /**
     * Provides OverflowInfo about funInteraction or sceneAnimation form
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice
     * @since 20
     */
    interface OverflowInfo {
        /**
         * The overflow animation area
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        area: Rect;
        /**
         * The overflow animation duration, unit is ms
         * Unit: milliseconds, The value must be an integer within [0,3500].
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        duration: number;
        /**
         * Whether use default animation, default is true
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        useDefaultAnimation?: boolean;
    }
    /**
     * Indicates rectangle, unit is vp.
     *
     * @syscap SystemCapability.Ability.Form
     * @atomicservice
     * @since 20
     */
    interface Rect {
        /**
         * The left position of Rect
         * Unit: vp.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        left: number;
        /**
         * The top position of Rect
         * Unit: vp.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        top: number;
        /**
         * The width of Rect
         * Unit: vp.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        width: number;
        /**
         * The height of Rect
         * Unit: vp.
         *
         * @syscap SystemCapability.Ability.Form
         * @atomicservice
         * @since 20
         */
        height: number;
    }
    /**
     * The fun interaction form params.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @since 20
     */
    interface FunInteractionParams {
        /**
         * The ability name of the fun interaction form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        abilityName?: string;
        /**
         * The bundle name used by game engine.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        targetBundleName: string;
        /**
         * The sub bundle name used by game engine.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        subBundleName: string;
        /**
         * duration of the fun interaction form will be paused if not operate.
         * Unit: milliseconds, The value must be an integer within [0,60000]. Default value: 10000.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        keepStateDuration?: number;
    }
    /**
     * The scene animation form params.
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @since 20
     */
    interface SceneAnimationParams {
        /**
         * Ability name of the scene animation form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        abilityName: string;
        /**
         * Indicates disabled desktop behaviors, only takes effect for system app.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        disabledDesktopBehaviors?: string;
        /**
         * The trigger types of the scene animation.
         *
         * @type { ?Array<SceneAnimationTriggerType> }
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        triggerTypes?: Array<SceneAnimationTriggerType>;
    }
    /**
     * Provides OverflowRequest about request/cancel form's overflow
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @since 20
     */
    interface OverflowRequest {
        /**
         * The form id about request/cancel overflow animation
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        formId: string;
        /**
         * Whether the form request or cancel overflow animation
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        isOverflow: boolean;
        /**
         * The form's overflow animation parameter
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        overflowInfo?: OverflowInfo;
    }
    /**
     * ChangeSceneAnimationStateRequest
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @since 20
     */
    interface ChangeSceneAnimationStateRequest {
        /**
         * The form id about request change scene animation state
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        formId: string;
        /**
         * The state of scene animation. 0 means deactivate, 1 means activate
         * The value must be an integer within [0,1].
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @since 20
         */
        state: number;
    }
    /**
     * Get form rect info callback
     *
     * @param { string } formId
     * @returns { Promise<formInfo.Rect> } form rect info
     * @throws { BusinessError } 202 - Permission verification failed. A non-system application calls a system API.
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @since 20
     */
    type GetFormRectInfoCallback = (formId: string) => Promise<formInfo.Rect>;
    /**
     * Get live form status info callback
     *
     * @returns { Record<string, string> } form status info, the key is formId, value is one of "INACTIVE" "PAUSE" "ACTIVE".
     * @throws { BusinessError } 202 - Permission verification failed. A non-system application calls a system API.
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @since 20
     */
    type GetLiveFormStatusCallback = () => Record<string, string>;
    /**
     * TemplateFormDetailInfo
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 23
     */
    interface TemplateFormDetailInfo {
        /**
         * Obtains the bundle name of the template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        bundleName: string;
        /**
         * Obtains the module name of the template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        moduleName: string;
        /**
         * Obtains the ability name of the template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        abilityName: string;
        /**
         * Obtains the form name of the template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        formName: string;
        /**
         * Obtains the form dimension of the template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        dimension: FormDimension;
        /**
         * Obtains the form detail Id of the template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        detailId: string;
        /**
         * Obtains the form display name of the template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        displayName: string;
        /**
         * Obtains the form description of the template form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        description: string;
    }
    /**
     * template form detail info callback.
     *
     * @param { Array<TemplateFormDetailInfo> } info - Template form detail info.
     * @throws { BusinessError } 202 - Permission verification failed. A non-system application calls a system API.
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 23
     */
    type TemplateFormDetailInfoCallback = (info: Array<TemplateFormDetailInfo>) => void;
    /**
     * PublishFormCrossBundleInfo
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 23
     */
    interface PublishFormCrossBundleInfo {
        /**
         * Obtains the caller bundle name of the form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        callerBundleName: string;
        /**
         * Obtains the target bundle name of the form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        targetBundleName: string;
        /**
         * Obtains the target template form detail id of the form.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 23
         */
        targetTemplateFormDetailId: string;
    }
    /**
     * publish form cross bundle control callback.
     *
     * @param { PublishFormCrossBundleInfo } info - Publish form cross bundle info.
     * @returns { boolean } Publish form cross bundle control result, true indicates success, false indicates failure.
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 23
     */
    type PublishFormCrossBundleControlCallback = (info: PublishFormCrossBundleInfo) => boolean;
    /**
     * The trigger type of the scene animation.
     *
     * @enum { number }
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 26.0.0
     */
    enum SceneAnimationTriggerType {
        /**
         * Shake.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        SHAKE = 1
    }
    /**
     * Get want parameters callback.
     *
     * @param { Array<formInfo.FormInfo> } formInfo - The list of the form information.
     * @returns { Array<Record<string, Object>> } The want parameters list of the forms.
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 26.0.0
     */
    type GetWantParamsCallback = (formInfo: Array<formInfo.FormInfo>) => Array<Record<string, Object>>;
    /**
     * FormCustomConfig
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 26.0.0
     */
    interface FormCustomConfig {
        /**
         * Obtains the bundle name of the form.
         *
         * @type { string }
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        bundleName: string;
        /**
         * Obtains the module name of the form.
         *
         * @type { string }
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        moduleName: string;
        /**
         * Obtains the ability name of the form.
         *
         * @type { string }
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        abilityName: string;
        /**
         * Obtains the form name of the form.
         *
         * @type { string }
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        formName: string;
        /**
         * Obtains whether the form shows in form center.
         *
         * @type { boolean }
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        isShowInFormCenter: boolean;
        /**
         * Obtains the related bundle name.
         *
         * @type { string }
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        relatedBundleName: string;
        /**
         * Obtains whether the form can be added repeatedly.
         *
         * @type { boolean }
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.0
         */
        isRepeatAdditionSupported: boolean;
    }
    /**
     * Callback for updating the forms.
     *
     * @param { Array<FormCustomConfig> } configInfo - the config info list of the forms.
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 26.0.0
     */
    type UpdateFormsConfigCallback = (configInfo: Array<FormCustomConfig>) => void;
    /**
     * callback for deleting the forms.
     *
     * @param { Array<string> } formIds - the form Id list of the forms to delete.
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 26.0.0
     */
    type DeleteFormsCallback = (formIds: Array<string>) => void;
    /**
       * FormHostServiceInfo
       *
       * @syscap SystemCapability.Ability.Form
       * @systemapi
       * @stagemodelonly
       * @since 26.0.1
       */
    interface FormHostServiceInfo {
        /**
         * The service name.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        serviceName: string;
        /**
         * The service display name.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        serviceDisplayName: string;
        /**
         * The display Id.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        displayId: string;
        /**
         * The custom data. By default, no value is passed.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        customData?: Record<string, string>;
    }
    /**
     * PeerFormHostServiceInfo
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 26.0.1
     */
    interface PeerFormHostServiceInfo {
        /**
         * The service name of the peer form host service.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        serviceName: string;
        /**
         * The service display name of the peer form host service.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        serviceDisplayName: string;
        /**
         * The display Id of the peer form host service.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        displayId: string;
        /**
         * The custom data of the peer form host service.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        customData?: Record<string, string>;
        /**
         * The device Id of the peer form host service. By default, no value is passed.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        deviceId: string;
        /**
         * The network Id of the peer form host service.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        networkId: string;
        /**
         * The service Id of the peer form host service.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        serviceId: string;
    }
    /**
     * PublishFormCrossDeviceResult
     *
     * @syscap SystemCapability.Ability.Form
     * @systemapi
     * @stagemodelonly
     * @since 26.0.1
     */
    interface PublishFormCrossDeviceResult {
        /**
         * The form Id of the form added to the peer form host service.
         *
         * @syscap SystemCapability.Ability.Form
         * @systemapi
         * @stagemodelonly
         * @since 26.0.1
         */
        formId: string;
    }
}
export default formInfo;
