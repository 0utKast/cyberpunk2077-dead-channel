// ============================================================================
// Dead Channel (Canal Muerto) — Monitor SimStim 440x440 (1984) + Circuito Cableado CCTV/Torreta
// ============================================================================

module DeadChannel

@addField(QuestTrackerGameController)
private let m_dcSimHud: ref<DeadChannelSimStimHudWidget>;

@wrapMethod(QuestTrackerGameController)
protected cb func OnInitialize() -> Bool {
    let ok: Bool = wrappedMethod();
    let root: ref<inkCompoundWidget> = this.GetRootWidget() as inkCompoundWidget;
    if IsDefined(root) {
        let controller: ref<DeadChannelSimStimHudWidget> = new DeadChannelSimStimHudWidget();
        controller.Build(root);
        this.m_dcSimHud = controller;
        let player: ref<PlayerPuppet> = this.GetPlayerControlledObject() as PlayerPuppet;
        if IsDefined(player) {
            let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(player.GetGame());
            if IsDefined(sys) {
                sys.RegisterSimStimHud(controller);
            }
        }
    }
    return ok;
}

@wrapMethod(QuestTrackerGameController)
protected cb func OnUninitialize() -> Bool {
    if IsDefined(this.m_dcSimHud) {
        this.m_dcSimHud.ForceHide();
        let player: ref<PlayerPuppet> = this.GetPlayerControlledObject() as PlayerPuppet;
        if IsDefined(player) {
            let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(player.GetGame());
            if IsDefined(sys) {
                sys.UnregisterSimStimHud(this.m_dcSimHud);
            }
        }
        this.m_dcSimHud = null;
    }
    return wrappedMethod();
}

// ----------------------------------------------------------------------------
// Widget Monocromo Fósforo Verde (440x440) del Enlace SimStim y Coaxial CCTV
// ----------------------------------------------------------------------------

public class DeadChannelSimStimHudWidget extends IScriptable {
    private let m_panel: wref<inkCanvas>;
    private let m_borderTop: wref<inkRectangle>;
    private let m_borderBottom: wref<inkRectangle>;
    private let m_borderLeft: wref<inkRectangle>;
    private let m_borderRight: wref<inkRectangle>;
    private let m_headerText: wref<inkText>;
    private let m_modeBadge: wref<inkText>;
    private let m_reticleRingH: wref<inkRectangle>;
    private let m_reticleRingV: wref<inkRectangle>;
    private let m_scanLine: wref<inkRectangle>;
    private let m_scanProxy: ref<inkAnimProxy>;
    private let m_waveBars: array<wref<inkRectangle>>;
    private let m_statusText: wref<inkText>;
    private let m_detailText: wref<inkText>;
    private let m_signalText: wref<inkText>;
    private let m_isVisible: Bool;
    private let m_lastMode: CName;
    private let m_lastAlert: Bool;

    public final func Build(root: ref<inkCompoundWidget>) -> Void {
        if !IsDefined(root) {
            return;
        }
        let existing: wref<inkWidget> = root.GetWidget(n"dc_simstim_hud_440");
        if IsDefined(existing) {
            root.RemoveChild(existing);
        }

        let panel: ref<inkCanvas> = new inkCanvas();
        panel.SetName(n"dc_simstim_hud_440");
        panel.SetSize(400.0, 316.0);
        panel.SetAnchor(inkEAnchor.TopLeft);
        panel.SetAnchorPoint(new Vector2(0.0, 0.0));
        panel.SetMargin(new inkMargin(20.0, 520.0, 0.0, 0.0));
        panel.SetVisible(false);
        panel.Reparent(root);
        this.m_panel = panel;

        // Fondo oscuro fósforo-cobre 1984
        let bg: ref<inkRectangle> = new inkRectangle();
        bg.SetName(n"dc_sim_bg");
        bg.SetAnchor(inkEAnchor.Fill);
        bg.SetTintColor(new HDRColor(0.012, 0.032, 0.020, 0.92));
        bg.Reparent(panel);

        // Marco exterior 2px
        let bTop: ref<inkRectangle> = new inkRectangle();
        bTop.SetAnchor(inkEAnchor.TopFillHorizontaly);
        bTop.SetSize(400.0, 2.0);
        bTop.SetTintColor(new HDRColor(0.24, 0.96, 0.50, 0.90));
        bTop.Reparent(panel);
        this.m_borderTop = bTop;

        let bBot: ref<inkRectangle> = new inkRectangle();
        bBot.SetAnchor(inkEAnchor.BottomFillHorizontaly);
        bBot.SetSize(400.0, 2.0);
        bBot.SetTintColor(new HDRColor(0.24, 0.96, 0.50, 0.90));
        bBot.Reparent(panel);
        this.m_borderBottom = bBot;

        let bLeft: ref<inkRectangle> = new inkRectangle();
        bLeft.SetAnchor(inkEAnchor.LeftFillVerticaly);
        bLeft.SetSize(2.0, 316.0);
        bLeft.SetTintColor(new HDRColor(0.24, 0.96, 0.50, 0.90));
        bLeft.Reparent(panel);
        this.m_borderLeft = bLeft;

        let bRight: ref<inkRectangle> = new inkRectangle();
        bRight.SetAnchor(inkEAnchor.RightFillVerticaly);
        bRight.SetSize(2.0, 316.0);
        bRight.SetTintColor(new HDRColor(0.24, 0.96, 0.50, 0.90));
        bRight.Reparent(panel);
        this.m_borderRight = bRight;

        // Barra superior de cabecera CRT
        let headerBg: ref<inkRectangle> = new inkRectangle();
        headerBg.SetAnchor(inkEAnchor.TopFillHorizontaly);
        headerBg.SetMargin(new inkMargin(4.0, 4.0, 4.0, 0.0));
        headerBg.SetSize(392.0, 40.0);
        headerBg.SetTintColor(new HDRColor(0.024, 0.080, 0.044, 0.90));
        headerBg.Reparent(panel);

        let headerText: ref<inkText> = new inkText();
        headerText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        headerText.SetFontStyle(n"Bold");
        headerText.SetFontSize(20);
        headerText.SetAnchor(inkEAnchor.TopLeft);
        headerText.SetMargin(new inkMargin(12.0, 10.0, 0.0, 0.0));
        headerText.SetTintColor(new HDRColor(0.32, 1.00, 0.56, 1.0));
        headerText.SetText("SIMSTIM // SABLE-04");
        headerText.Reparent(panel);
        this.m_headerText = headerText;

        let modeBadge: ref<inkText> = new inkText();
        modeBadge.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        modeBadge.SetFontStyle(n"Bold");
        modeBadge.SetFontSize(16);
        modeBadge.SetAnchor(inkEAnchor.TopRight);
        modeBadge.SetAnchorPoint(new Vector2(1.0, 0.0));
        modeBadge.SetHorizontalAlignment(textHorizontalAlignment.Right);
        modeBadge.SetMargin(new inkMargin(0.0, 12.0, 12.0, 0.0));
        modeBadge.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 1.0));
        modeBadge.SetText("[COAX 1984]");
        modeBadge.Reparent(panel);
        this.m_modeBadge = modeBadge;

        // Visor central de osciloscopio / óptica (364 x 132)
        let scopeCanvas: ref<inkCanvas> = new inkCanvas();
        scopeCanvas.SetName(n"dc_sim_scope");
        scopeCanvas.SetAnchor(inkEAnchor.TopLeft);
        scopeCanvas.SetMargin(new inkMargin(18.0, 48.0, 0.0, 0.0));
        scopeCanvas.SetSize(364.0, 132.0);
        scopeCanvas.Reparent(panel);

        let scopeBg: ref<inkRectangle> = new inkRectangle();
        scopeBg.SetAnchor(inkEAnchor.Fill);
        scopeBg.SetTintColor(new HDRColor(0.006, 0.022, 0.012, 0.96));
        scopeBg.Reparent(scopeCanvas);

        // Retícula ortogonal
        let gridH: ref<inkRectangle> = new inkRectangle();
        gridH.SetAnchor(inkEAnchor.TopLeft);
        gridH.SetMargin(new inkMargin(0.0, 65.0, 0.0, 0.0));
        gridH.SetSize(364.0, 1.5);
        gridH.SetTintColor(new HDRColor(0.16, 0.58, 0.32, 0.42));
        gridH.Reparent(scopeCanvas);
        this.m_reticleRingH = gridH;

        let gridV: ref<inkRectangle> = new inkRectangle();
        gridV.SetAnchor(inkEAnchor.TopLeft);
        gridV.SetMargin(new inkMargin(181.0, 0.0, 0.0, 0.0));
        gridV.SetSize(1.5, 132.0);
        gridV.SetTintColor(new HDRColor(0.16, 0.58, 0.32, 0.42));
        gridV.Reparent(scopeCanvas);
        this.m_reticleRingV = gridV;

        // Línea horizontal móvil CRT
        let scanLine: ref<inkRectangle> = new inkRectangle();
        scanLine.SetAnchor(inkEAnchor.TopLeft);
        scanLine.SetMargin(new inkMargin(0.0, 6.0, 0.0, 0.0));
        scanLine.SetSize(364.0, 2.5);
        scanLine.SetTintColor(new HDRColor(0.36, 1.00, 0.60, 0.68));
        scanLine.Reparent(scopeCanvas);
        this.m_scanLine = scanLine;

        // Barras de forma de onda neuronal / señal CCTV (ancladas arriba hacia adentro)
        ArrayClear(this.m_waveBars);
        let barHeights: array<Float> = [30.0, 56.0, 84.0, 46.0, 102.0, 74.0, 52.0, 34.0];
        let bIdx: Int32 = 0;
        while bIdx < ArraySize(barHeights) {
            let bh: Float = barHeights[bIdx];
            let bar: ref<inkRectangle> = new inkRectangle();
            bar.SetAnchor(inkEAnchor.BottomLeft);
            bar.SetAnchorPoint(new Vector2(0.0, 1.0));
            bar.SetMargin(new inkMargin(34.0 + Cast<Float>(bIdx) * 40.0, 0.0, 0.0, 8.0));
            bar.SetSize(16.0, bh);
            bar.SetTintColor(new HDRColor(0.24, 0.94, 0.52, 0.78));
            bar.Reparent(scopeCanvas);
            ArrayPush(this.m_waveBars, bar);
            bIdx += 1;
        }

        // Separador inferior del osciloscopio
        let divRule: ref<inkRectangle> = new inkRectangle();
        divRule.SetAnchor(inkEAnchor.TopLeft);
        divRule.SetMargin(new inkMargin(18.0, 186.0, 0.0, 0.0));
        divRule.SetSize(364.0, 2.0);
        divRule.SetTintColor(new HDRColor(0.20, 0.80, 0.44, 0.72));
        divRule.Reparent(panel);

        // Textos de telemetría
        let statusText: ref<inkText> = new inkText();
        statusText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        statusText.SetFontStyle(n"Bold");
        statusText.SetFontSize(19);
        statusText.SetAnchor(inkEAnchor.TopLeft);
        statusText.SetMargin(new inkMargin(18.0, 194.0, 18.0, 0.0));
        statusText.SetWrapping(true, 364.0, textWrappingPolicy.Default);
        statusText.SetTintColor(new HDRColor(0.84, 1.00, 0.88, 1.0));
        statusText.SetText("SIMSTIM LINK");
        statusText.Reparent(panel);
        this.m_statusText = statusText;

        let detailText: ref<inkText> = new inkText();
        detailText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        detailText.SetFontStyle(n"Semi-Bold");
        detailText.SetFontSize(16);
        detailText.SetAnchor(inkEAnchor.TopLeft);
        detailText.SetMargin(new inkMargin(18.0, 232.0, 18.0, 0.0));
        detailText.SetWrapping(true, 364.0, textWrappingPolicy.Default);
        detailText.SetTintColor(new HDRColor(0.26, 0.92, 0.52, 0.96));
        detailText.SetText("VECTOR // READY");
        detailText.Reparent(panel);
        this.m_detailText = detailText;

        let signalText: ref<inkText> = new inkText();
        signalText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        signalText.SetFontStyle(n"Semi-Bold");
        signalText.SetFontSize(16);
        signalText.SetAnchor(inkEAnchor.BottomLeft);
        signalText.SetAnchorPoint(new Vector2(0.0, 1.0));
        signalText.SetMargin(new inkMargin(18.0, 0.0, 18.0, 8.0));
        signalText.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 0.96));
        signalText.SetText("14.2 MHz COAXIAL");
        signalText.Reparent(panel);
        this.m_signalText = signalText;

        this.m_isVisible = false;
        this.m_lastMode = n"None";
        this.m_lastAlert = false;
    }

    private final func EnsureScanAnimRunning(fastAlert: Bool) -> Void {
        if !IsDefined(this.m_scanLine) {
            return;
        }
        if IsDefined(this.m_scanProxy) && this.m_scanProxy.IsPlaying() && Equals(this.m_lastAlert, fastAlert) {
            return;
        }
        if IsDefined(this.m_scanProxy) {
            this.m_scanProxy.Stop(true);
        }
        let animDef: ref<inkAnimDef> = new inkAnimDef();
        let moveInterp: ref<inkAnimMargin> = new inkAnimMargin();
        moveInterp.SetDuration(fastAlert ? 1.10 : 2.35);
        moveInterp.SetStartMargin(new inkMargin(0.0, 6.0, 0.0, 0.0));
        moveInterp.SetEndMargin(new inkMargin(0.0, 124.0, 0.0, 0.0));
        moveInterp.SetType(inkanimInterpolationType.Linear);
        animDef.AddInterpolator(moveInterp);

        let opts: inkAnimOptions;
        opts.loopInfinite = true;
        opts.loopType = inkanimLoopType.PingPong;
        this.m_scanProxy = this.m_scanLine.PlayAnimationWithOptions(animDef, opts);
    }

    public final func ForceHide() -> Void {
        if IsDefined(this.m_panel) {
            this.m_panel.SetVisible(false);
        }
        this.m_isVisible = false;
        if IsDefined(this.m_scanProxy) {
            this.m_scanProxy.Stop(true);
        }
    }

    public final func ApplyState(
        visible: Bool,
        modeTag: CName,
        headerStr: String,
        badgeStr: String,
        statusStr: String,
        detailStr: String,
        signalStr: String,
        alertMode: Bool
    ) -> Void {
        if !IsDefined(this.m_panel) {
            return;
        }
        if !visible {
            if this.m_isVisible {
                this.m_panel.SetVisible(false);
                this.m_isVisible = false;
                if IsDefined(this.m_scanProxy) {
                    this.m_scanProxy.Stop(true);
                }
            }
            return;
        }
        if !this.m_isVisible {
            this.m_panel.SetVisible(true);
            this.m_isVisible = true;
        }
        this.EnsureScanAnimRunning(alertMode);

        let accentColor: HDRColor = alertMode
            ? new HDRColor(1.00, 0.34, 0.16, 0.96)
            : (Equals(modeTag, n"cam") ? new HDRColor(0.96, 0.68, 0.16, 0.96) : new HDRColor(0.24, 0.96, 0.50, 0.92));

        if IsDefined(this.m_borderTop) { this.m_borderTop.SetTintColor(accentColor); }
        if IsDefined(this.m_borderBottom) { this.m_borderBottom.SetTintColor(accentColor); }
        if IsDefined(this.m_borderLeft) { this.m_borderLeft.SetTintColor(accentColor); }
        if IsDefined(this.m_borderRight) { this.m_borderRight.SetTintColor(accentColor); }
        if IsDefined(this.m_scanLine) { this.m_scanLine.SetTintColor(accentColor); }

        if IsDefined(this.m_headerText) { this.m_headerText.SetText(headerStr); }
        if IsDefined(this.m_modeBadge) {
            this.m_modeBadge.SetText(badgeStr);
            this.m_modeBadge.SetTintColor(accentColor);
        }
        if IsDefined(this.m_statusText) { this.m_statusText.SetText(statusStr); }
        if IsDefined(this.m_detailText) { this.m_detailText.SetText(detailStr); }
        if IsDefined(this.m_signalText) { this.m_signalText.SetText(signalStr); }

        // Actualiza altura visual de barras de onda al cambiar de modo
        let baseScale: Float = Equals(modeTag, n"cam") ? 0.72 : (alertMode ? 1.18 : 1.00);
        let defaultHeights: array<Float> = [30.0, 56.0, 84.0, 46.0, 102.0, 74.0, 52.0, 34.0];
        let k: Int32 = 0;
        while k < ArraySize(this.m_waveBars) && k < ArraySize(defaultHeights) {
            if IsDefined(this.m_waveBars[k]) {
                let targetH: Float = ClampF(defaultHeights[k] * baseScale, 14.0, 116.0);
                this.m_waveBars[k].SetSize(16.0, targetH);
                this.m_waveBars[k].SetTintColor(accentColor);
            }
            k += 1;
        }
        this.m_lastMode = modeTag;
        this.m_lastAlert = alertMode;
    }
}

// ----------------------------------------------------------------------------
// Control Cableado de Cámaras CCTV y Torreta Kuang-0 (Sin Wi-Fi)
// ----------------------------------------------------------------------------

@addMethod(ScriptableDeviceComponentPS)
public final func DcConfigureSecurityCamera() -> Void {
    this.SetPlayerTakeOverControl(true);
    this.m_canBeInDeviceChain = true;
    this.SetDeviceState(EDeviceStatus.ON);
    this.m_shouldScannerShowStatus = true;
    this.m_shouldScannerShowNetwork = true;
}

@addMethod(ScriptableDeviceComponentPS)
public final func DcBuildTakeOverAction() -> ref<ToggleTakeOverControl> {
    return this.ActionToggleTakeOverControl();
}

@addMethod(SecurityTurretControllerPS)
public final func DcConfigureSecurityTurret(detectionActive: Bool) -> Void {
    this.SetPlayerTakeOverControl(true);
    this.SetDeviceState(EDeviceStatus.ON);
    this.m_shouldScannerShowStatus = true;
    this.m_shouldScannerShowNetwork = true;
    if detectionActive {
        this.ExecutePSAction(this.ActionQuestSetDetectionToTrue());
    } else {
        this.ExecutePSAction(this.ActionQuestSetDetectionToFalse());
    }
}

@addMethod(SecurityTurretControllerPS)
public final func DcDisableSecurityTurret() -> Void {
    this.ExecutePSAction(this.ActionQuestSetDetectionToFalse());
    this.ExecutePSAction(this.ActionQuestForceDisabled());
    this.SetBlockSecurityWakeUp(true);
}

@wrapMethod(SecurityTurretControllerPS)
public final func OnRipOff(evt: ref<RipOff>) -> EntityNotificationType {
    let res: EntityNotificationType = wrappedMethod(evt);
    let myId: EntityID = PersistentID.ExtractEntityID(this.GetID());
    let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(this.GetGameInstance());
    if IsDefined(sys) && IsDefined(sys.m_act02) && sys.m_act02.IsAct02Turret(myId) {
        sys.m_act02.OnTurretSubverted();
    } else if IsDefined(sys) && IsDefined(sys.m_act04) && sys.m_act04.IsAct04Turret(myId) {
        sys.m_act04.OnTurretSubverted(myId);
    }
    return res;
}

@wrapMethod(TakeOverControlSystem)
private final func OnRequestTakeControl(request: ref<RequestTakeControl>) -> Void {
    wrappedMethod(request);
    let ctrlObj: ref<GameObject> = this.GetControlledObject();
    if IsDefined(ctrlObj) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(ctrlObj.GetGame());
        if IsDefined(sys) && IsDefined(sys.m_act02) && sys.m_act02.IsAct02Camera(ctrlObj.GetEntityID()) {
            let chain: array<SWidgetPackage>;
            sys.m_act02.PopulateAct02CameraChain(chain, ctrlObj.GetEntityID());
            if ArraySize(chain) > 1 {
                GameInstance.GetBlackboardSystem(ctrlObj.GetGame()).Get(GetAllBlackboardDefs().DeviceTakeControl).SetVariant(GetAllBlackboardDefs().DeviceTakeControl.DevicesChain, ToVariant(chain));
                this.ShowChainControls(true);
            }
            sys.m_act02.OnCameraTakenOver(ctrlObj.GetEntityID());
        }
    }
}

@wrapMethod(TakeOverControlSystem)
private final func ToggleToOtherDeviceFromChain(const otherPackage: script_ref<SWidgetPackage>) -> Void {
    wrappedMethod(otherPackage);
    let ctrlObj: ref<GameObject> = this.GetControlledObject();
    if IsDefined(ctrlObj) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(ctrlObj.GetGame());
        if IsDefined(sys) && IsDefined(sys.m_act02) && sys.m_act02.IsAct02Camera(ctrlObj.GetEntityID()) {
            let chain: array<SWidgetPackage>;
            sys.m_act02.PopulateAct02CameraChain(chain, ctrlObj.GetEntityID());
            if ArraySize(chain) > 1 {
                GameInstance.GetBlackboardSystem(ctrlObj.GetGame()).Get(GetAllBlackboardDefs().DeviceTakeControl).SetVariant(GetAllBlackboardDefs().DeviceTakeControl.DevicesChain, ToVariant(chain));
                this.ShowChainControls(true);
            }
            sys.m_act02.OnCameraTakenOver(ctrlObj.GetEntityID());
        }
    }
}

@wrapMethod(TakeOverControlSystem)
private final func ToggleToMainPlayerObject() -> Void {
    let prevObj: ref<GameObject> = this.GetControlledObject();
    wrappedMethod();
    if IsDefined(prevObj) {
        let sys: ref<DeadChannelSystem> = DeadChannelSystem.GetInstance(prevObj.GetGame());
        if IsDefined(sys) && IsDefined(sys.m_act02) {
            sys.m_act02.OnCameraReleased();
        }
    }
}
