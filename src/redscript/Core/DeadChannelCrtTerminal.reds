// Canal Muerto / Dead Channel — Terminal Analógico CRT 1984 (Pre-DataKrash)
// Reutiliza Codeware.UI (InGamePopup) con estética monocroma fósforo verde + ámbar de 1984.
module DeadChannel

import Codeware.UI.*

public class DeadChannelCrtArchivePopup extends InGamePopup {
    private let m_sys: wref<DeadChannelSystem>;
    private let m_selectedIndex: Int32;
    private let m_currentPage: Int32;
    private let m_inputArmed: Bool;
    private let m_notifiedClose: Bool;
    private let m_scanlineProxy: ref<inkAnimProxy>;

    private let m_progressText: wref<inkText>;
    private let m_docTitleText: wref<inkText>;
    private let m_docMetaText: wref<inkText>;
    private let m_docStatusText: wref<inkText>;
    private let m_docBodyText: wref<inkText>;
    private let m_pageText: wref<inkText>;

    private let m_prevPageBtnBg: wref<inkRectangle>;
    private let m_nextPageBtnBg: wref<inkRectangle>;
    private let m_closeBtnBg: wref<inkRectangle>;

    private let m_rowBgs: array<wref<inkRectangle>>;
    private let m_rowPips: array<wref<inkRectangle>>;
    private let m_rowTexts: array<wref<inkText>>;

    public final func Setup(sys: ref<DeadChannelSystem>, initialDocIndex: Int32) -> Void {
        this.m_sys = sys;
        if initialDocIndex >= 1 && initialDocIndex <= 22 {
            this.m_selectedIndex = initialDocIndex;
        } else {
            this.m_selectedIndex = 1;
        }
        this.m_currentPage = 1;
        this.m_inputArmed = false;
        this.m_notifiedClose = false;
    }

    public func UseCursor() -> Bool {
        return true;
    }

    protected func CreateVignette() -> Void {
        let root: ref<inkCompoundWidget> = this.GetRootCompoundWidget();
        if !IsDefined(root) {
            return;
        }
        let backdrop: ref<inkRectangle> = new inkRectangle();
        backdrop.SetName(n"dc_crt_backdrop");
        backdrop.SetAnchor(inkEAnchor.Fill);
        backdrop.SetTintColor(new HDRColor(0.010, 0.024, 0.015, 0.88));
        backdrop.Reparent(root);
    }

    protected func CreateContainer() -> Void {
        let root: ref<inkCompoundWidget> = this.GetRootCompoundWidget();
        if !IsDefined(root) {
            return;
        }

        let container: ref<inkCanvas> = new inkCanvas();
        container.SetName(n"dc_crt_container");
        container.SetAnchor(inkEAnchor.Centered);
        container.SetAnchorPoint(new Vector2(0.50, 0.50));
        container.SetMargin(new inkMargin(0.0, 0.0, 0.0, 0.0));
        container.SetSize(2680.0, 1540.0);
        container.SetInteractive(true);
        container.Reparent(root);

        this.m_container = container;
        this.SetContainerWidget(container);

        // Marco metálico exterior (bezel industrial 1984)
        let bezelRim: ref<inkRectangle> = new inkRectangle();
        bezelRim.SetName(n"dc_crt_bezel_rim");
        bezelRim.SetAnchor(inkEAnchor.Fill);
        bezelRim.SetTintColor(new HDRColor(0.10, 0.42, 0.22, 0.90));
        bezelRim.Reparent(container);

        let bezelBody: ref<inkRectangle> = new inkRectangle();
        bezelBody.SetName(n"dc_crt_bezel_body");
        bezelBody.SetAnchor(inkEAnchor.Fill);
        bezelBody.SetMargin(new inkMargin(4.0, 4.0, 4.0, 4.0));
        bezelBody.SetTintColor(new HDRColor(0.018, 0.024, 0.020, 0.99));
        bezelBody.Reparent(container);

        // Cristal del monitor CRT con borde interior fósforo
        let glassRim: ref<inkRectangle> = new inkRectangle();
        glassRim.SetName(n"dc_crt_glass_rim");
        glassRim.SetAnchor(inkEAnchor.Fill);
        glassRim.SetMargin(new inkMargin(22.0, 22.0, 22.0, 22.0));
        glassRim.SetTintColor(new HDRColor(0.18, 0.78, 0.40, 0.72));
        glassRim.Reparent(container);

        let screenCanvas: ref<inkCanvas> = new inkCanvas();
        screenCanvas.SetName(n"dc_crt_screen");
        screenCanvas.SetAnchor(inkEAnchor.Fill);
        screenCanvas.SetMargin(new inkMargin(25.0, 25.0, 25.0, 25.0));
        screenCanvas.Reparent(container);

        let screenBg: ref<inkRectangle> = new inkRectangle();
        screenBg.SetName(n"dc_crt_screen_bg");
        screenBg.SetAnchor(inkEAnchor.Fill);
        screenBg.SetTintColor(new HDRColor(0.008, 0.022, 0.013, 0.99));
        screenBg.Reparent(screenCanvas);

        // Haz de barrido sutil CRT
        let scanBar: ref<inkRectangle> = new inkRectangle();
        scanBar.SetName(n"dc_crt_scanbar");
        scanBar.SetAnchor(inkEAnchor.TopFillHorizontaly);
        scanBar.SetSize(2630.0, 10.0);
        scanBar.SetTintColor(new HDRColor(0.24, 0.96, 0.50, 0.055));
        scanBar.Reparent(screenCanvas);

        let scanAnim: ref<inkAnimDef> = new inkAnimDef();
        let scanMargin: ref<inkAnimMargin> = new inkAnimMargin();
        scanMargin.SetStartMargin(new inkMargin(0.0, 0.0, 0.0, 0.0));
        scanMargin.SetEndMargin(new inkMargin(0.0, 1476.0, 0.0, 0.0));
        scanMargin.SetDuration(4.20);
        scanAnim.AddInterpolator(scanMargin);
        let scanOpts: inkAnimOptions;
        scanOpts.loopType = inkanimLoopType.Cycle;
        scanOpts.loopInfinite = true;
        this.m_scanlineProxy = scanBar.PlayAnimationWithOptions(scanAnim, scanOpts);

        // Cabecera superior
        let headerCanvas: ref<inkCanvas> = new inkCanvas();
        headerCanvas.SetName(n"dc_crt_header");
        headerCanvas.SetAnchor(inkEAnchor.TopFillHorizontaly);
        headerCanvas.SetSize(2630.0, 126.0);
        headerCanvas.Reparent(screenCanvas);

        let headerBg: ref<inkRectangle> = new inkRectangle();
        headerBg.SetName(n"dc_crt_header_bg");
        headerBg.SetAnchor(inkEAnchor.Fill);
        headerBg.SetTintColor(new HDRColor(0.014, 0.050, 0.028, 0.72));
        headerBg.Reparent(headerCanvas);

        let bannerTitle: ref<inkText> = new inkText();
        bannerTitle.SetName(n"dc_crt_banner_title");
        bannerTitle.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        bannerTitle.SetFontStyle(n"Bold");
        bannerTitle.SetFontSize(42);
        bannerTitle.SetAnchor(inkEAnchor.TopLeft);
        bannerTitle.SetMargin(new inkMargin(36.0, 20.0, 0.0, 0.0));
        bannerTitle.SetTintColor(new HDRColor(0.26, 0.98, 0.52, 1.0));
        bannerTitle.SetText(this.Loc(n"dc_crt_banner_title", "SARCÓFAGO MAGNÉTICO 1986-X // ARCHIVO ANALÓGICO"));
        bannerTitle.Reparent(headerCanvas);

        let bannerSub: ref<inkText> = new inkText();
        bannerSub.SetName(n"dc_crt_banner_sub");
        bannerSub.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        bannerSub.SetFontStyle(n"Medium");
        bannerSub.SetFontSize(22);
        bannerSub.SetAnchor(inkEAnchor.TopLeft);
        bannerSub.SetMargin(new inkMargin(36.0, 76.0, 0.0, 0.0));
        bannerSub.SetTintColor(new HDRColor(0.16, 0.68, 0.36, 0.92));
        bannerSub.SetText(this.Loc(n"dc_crt_banner_sub", "NODO LOCAL DESCONECTADO DE LA RED · MEMORIA EN CINTA DE 1984 · PRE-DATAKRASH"));
        bannerSub.Reparent(headerCanvas);

        let progText: ref<inkText> = new inkText();
        progText.SetName(n"dc_crt_progress");
        progText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        progText.SetFontStyle(n"Bold");
        progText.SetFontSize(30);
        progText.SetAnchor(inkEAnchor.TopRight);
        progText.SetHorizontalAlignment(textHorizontalAlignment.Right);
        progText.SetMargin(new inkMargin(0.0, 42.0, 36.0, 0.0));
        progText.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 1.0));
        progText.SetText("04 / 22");
        progText.Reparent(headerCanvas);
        this.m_progressText = progText;

        // Separador horizontal superior
        let topRule: ref<inkRectangle> = new inkRectangle();
        topRule.SetName(n"dc_crt_top_rule");
        topRule.SetAnchor(inkEAnchor.TopFillHorizontaly);
        topRule.SetMargin(new inkMargin(0.0, 126.0, 0.0, 0.0));
        topRule.SetSize(2630.0, 3.0);
        topRule.SetTintColor(new HDRColor(0.20, 0.84, 0.44, 0.78));
        topRule.Reparent(screenCanvas);

        // Cuerpo dividido: directorio izquierdo (22 expedientes) + lector derecho
        let bodyRow: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        bodyRow.SetName(n"dc_crt_body_row");
        bodyRow.SetAnchor(inkEAnchor.TopLeft);
        bodyRow.SetMargin(new inkMargin(0.0, 132.0, 0.0, 0.0));
        bodyRow.SetSize(2630.0, 1272.0);
        bodyRow.Reparent(screenCanvas);

        // Columna izquierda: directorio (22 expedientes)
        let dirCol: ref<inkVerticalPanel> = new inkVerticalPanel();
        dirCol.SetName(n"dc_crt_dir_col");
        dirCol.SetSize(710.0, 1272.0);
        dirCol.SetPadding(new inkMargin(28.0, 10.0, 22.0, 10.0));
        dirCol.SetChildMargin(new inkMargin(0.0, 0.0, 0.0, 3.0));
        dirCol.Reparent(bodyRow);

        let dirHeader: ref<inkText> = new inkText();
        dirHeader.SetName(n"dc_crt_dir_header");
        dirHeader.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        dirHeader.SetFontStyle(n"Semi-Bold");
        dirHeader.SetFontSize(24);
        dirHeader.SetMargin(new inkMargin(4.0, 0.0, 0.0, 4.0));
        dirHeader.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 1.0));
        dirHeader.SetText(this.Loc(n"dc_crt_dir_header", "DIRECTORIO DE CINTA [22 EXPEDIENTES]"));
        dirHeader.Reparent(dirCol);

        ArrayClear(this.m_rowBgs);
        ArrayClear(this.m_rowPips);
        ArrayClear(this.m_rowTexts);

        let i: Int32 = 1;
        while i <= 22 {
            let rowCanvas: ref<inkCanvas> = new inkCanvas();
            rowCanvas.SetName(StringToName("dc_row_" + IntToString(i)));
            rowCanvas.SetSize(656.0, 46.0);
            rowCanvas.SetInteractive(true);
            rowCanvas.RegisterToCallback(n"OnRelease", this, n"OnRowRelease");
            rowCanvas.Reparent(dirCol);

            let rowBg: ref<inkRectangle> = new inkRectangle();
            rowBg.SetAnchor(inkEAnchor.Fill);
            rowBg.SetTintColor(new HDRColor(0.015, 0.045, 0.024, 0.65));
            rowBg.Reparent(rowCanvas);

            let rowPip: ref<inkRectangle> = new inkRectangle();
            rowPip.SetAnchor(inkEAnchor.TopLeft);
            rowPip.SetSize(8.0, 46.0);
            rowPip.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 0.0));
            rowPip.Reparent(rowCanvas);

            let rowLabel: ref<inkText> = new inkText();
            rowLabel.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
            rowLabel.SetFontStyle(n"Semi-Bold");
            rowLabel.SetFontSize(18);
            rowLabel.SetAnchor(inkEAnchor.CenterLeft);
            rowLabel.SetAnchorPoint(new Vector2(0.0, 0.5));
            rowLabel.SetMargin(new inkMargin(24.0, 0.0, 16.0, 0.0));
            rowLabel.SetTintColor(new HDRColor(0.22, 0.86, 0.44, 0.95));
            rowLabel.SetText((i < 10 ? "0" : "") + IntToString(i));
            rowLabel.Reparent(rowCanvas);

            ArrayPush(this.m_rowBgs, rowBg);
            ArrayPush(this.m_rowPips, rowPip);
            ArrayPush(this.m_rowTexts, rowLabel);
            i += 1;
        }

        // Divisor vertical central
        let vertRule: ref<inkRectangle> = new inkRectangle();
        vertRule.SetName(n"dc_crt_vert_rule");
        vertRule.SetSize(3.0, 1272.0);
        vertRule.SetTintColor(new HDRColor(0.18, 0.72, 0.38, 0.55));
        vertRule.Reparent(bodyRow);

        // Panel derecho: lector de expediente
        let readerPane: ref<inkCanvas> = new inkCanvas();
        readerPane.SetName(n"dc_crt_reader_pane");
        readerPane.SetSize(1917.0, 1272.0);
        readerPane.Reparent(bodyRow);

        let readerContent: ref<inkVerticalPanel> = new inkVerticalPanel();
        readerContent.SetName(n"dc_crt_reader_content");
        readerContent.SetAnchor(inkEAnchor.TopFillHorizontaly);
        readerContent.SetMargin(new inkMargin(44.0, 28.0, 44.0, 110.0));
        readerContent.SetChildMargin(new inkMargin(0.0, 0.0, 0.0, 14.0));
        readerContent.Reparent(readerPane);

        let docTitle: ref<inkText> = new inkText();
        docTitle.SetName(n"dc_crt_doc_title");
        docTitle.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        docTitle.SetFontStyle(n"Bold");
        docTitle.SetFontSize(38);
        docTitle.SetWrapping(true, 1800.0, textWrappingPolicy.Default);
        docTitle.SetTintColor(new HDRColor(0.32, 1.00, 0.56, 1.0));
        docTitle.Reparent(readerContent);
        this.m_docTitleText = docTitle;

        let metaRow: ref<inkCanvas> = new inkCanvas();
        metaRow.SetName(n"dc_crt_meta_row");
        metaRow.SetSize(1820.0, 42.0);
        metaRow.Reparent(readerContent);

        let docMeta: ref<inkText> = new inkText();
        docMeta.SetName(n"dc_crt_doc_meta");
        docMeta.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        docMeta.SetFontStyle(n"Semi-Bold");
        docMeta.SetFontSize(23);
        docMeta.SetAnchor(inkEAnchor.CenterLeft);
        docMeta.SetAnchorPoint(new Vector2(0.0, 0.5));
        docMeta.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 0.96));
        docMeta.Reparent(metaRow);
        this.m_docMetaText = docMeta;

        let docStatus: ref<inkText> = new inkText();
        docStatus.SetName(n"dc_crt_doc_status");
        docStatus.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        docStatus.SetFontStyle(n"Bold");
        docStatus.SetFontSize(23);
        docStatus.SetAnchor(inkEAnchor.CenterRight);
        docStatus.SetAnchorPoint(new Vector2(1.0, 0.5));
        docStatus.SetHorizontalAlignment(textHorizontalAlignment.Right);
        docStatus.SetTintColor(new HDRColor(0.24, 0.96, 0.50, 0.95));
        docStatus.Reparent(metaRow);
        this.m_docStatusText = docStatus;

        let docRule: ref<inkRectangle> = new inkRectangle();
        docRule.SetName(n"dc_crt_doc_rule");
        docRule.SetSize(1820.0, 2.0);
        docRule.SetMargin(new inkMargin(0.0, 2.0, 0.0, 12.0));
        docRule.SetTintColor(new HDRColor(0.18, 0.72, 0.38, 0.52));
        docRule.Reparent(readerContent);

        let docBody: ref<inkText> = new inkText();
        docBody.SetName(n"dc_crt_doc_body");
        docBody.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        docBody.SetFontStyle(n"Medium");
        docBody.SetFontSize(31);
        docBody.SetLineHeight(1.26);
        docBody.SetWrapping(true, 1800.0, textWrappingPolicy.Default);
        docBody.SetTintColor(new HDRColor(0.70, 0.98, 0.80, 1.0));
        docBody.Reparent(readerContent);
        this.m_docBodyText = docBody;

        // Barra inferior de paginación dentro del lector derecho
        let pageBar: ref<inkCanvas> = new inkCanvas();
        pageBar.SetName(n"dc_crt_page_bar");
        pageBar.SetAnchor(inkEAnchor.BottomFillHorizontaly);
        pageBar.SetMargin(new inkMargin(44.0, 0.0, 44.0, 24.0));
        pageBar.SetSize(1829.0, 62.0);
        pageBar.Reparent(readerPane);

        let pageText: ref<inkText> = new inkText();
        pageText.SetName(n"dc_crt_page_text");
        pageText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        pageText.SetFontStyle(n"Bold");
        pageText.SetFontSize(28);
        pageText.SetAnchor(inkEAnchor.CenterLeft);
        pageText.SetAnchorPoint(new Vector2(0.0, 0.5));
        pageText.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 1.0));
        pageText.Reparent(pageBar);
        this.m_pageText = pageText;

        let btnRow: ref<inkHorizontalPanel> = new inkHorizontalPanel();
        btnRow.SetName(n"dc_crt_page_btns");
        btnRow.SetAnchor(inkEAnchor.CenterRight);
        btnRow.SetAnchorPoint(new Vector2(1.0, 0.5));
        btnRow.SetFitToContent(true);
        btnRow.SetChildMargin(new inkMargin(16.0, 0.0, 0.0, 0.0));
        btnRow.Reparent(pageBar);

        this.m_prevPageBtnBg = this.CreateActionButton(btnRow, n"dc_btn_prev", this.Loc(n"dc_crt_btn_prev", "<  PAG 1"), 170.0, new HDRColor(0.24, 0.96, 0.50, 1.0));
        this.m_nextPageBtnBg = this.CreateActionButton(btnRow, n"dc_btn_next", this.Loc(n"dc_crt_btn_next", "PAG 2  >"), 170.0, new HDRColor(0.24, 0.96, 0.50, 1.0));
        this.m_closeBtnBg = this.CreateActionButton(btnRow, n"dc_btn_close", "[ESC / B]", 190.0, new HDRColor(0.96, 0.68, 0.16, 1.0));

        // Pie de pantalla inferior
        let botRule: ref<inkRectangle> = new inkRectangle();
        botRule.SetName(n"dc_crt_bot_rule");
        botRule.SetAnchor(inkEAnchor.BottomFillHorizontaly);
        botRule.SetMargin(new inkMargin(0.0, 0.0, 0.0, 74.0));
        botRule.SetSize(2630.0, 3.0);
        botRule.SetTintColor(new HDRColor(0.20, 0.84, 0.44, 0.78));
        botRule.Reparent(screenCanvas);

        let footerCanvas: ref<inkCanvas> = new inkCanvas();
        footerCanvas.SetName(n"dc_crt_footer");
        footerCanvas.SetAnchor(inkEAnchor.BottomFillHorizontaly);
        footerCanvas.SetSize(2630.0, 74.0);
        footerCanvas.Reparent(screenCanvas);

        let footerBg: ref<inkRectangle> = new inkRectangle();
        footerBg.SetAnchor(inkEAnchor.Fill);
        footerBg.SetTintColor(new HDRColor(0.014, 0.050, 0.028, 0.72));
        footerBg.Reparent(footerCanvas);

        let navHint: ref<inkText> = new inkText();
        navHint.SetName(n"dc_crt_nav_hint");
        navHint.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        navHint.SetFontStyle(n"Semi-Bold");
        navHint.SetFontSize(23);
        navHint.SetAnchor(inkEAnchor.CenterLeft);
        navHint.SetAnchorPoint(new Vector2(0.0, 0.5));
        navHint.SetMargin(new inkMargin(36.0, 0.0, 0.0, 0.0));
        navHint.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 0.96));
        navHint.SetText(this.Loc(n"dc_crt_nav_hint", "[W/S o D-Pad Arriba/Abajo] Elegir archivo   ·   [A/D o LB/RB] Cambiar página   ·   [ESC / B] Cerrar CRT"));
        navHint.Reparent(footerCanvas);

        let footerTag: ref<inkText> = new inkText();
        footerTag.SetName(n"dc_crt_footer_tag");
        footerTag.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        footerTag.SetFontStyle(n"Medium");
        footerTag.SetFontSize(21);
        footerTag.SetAnchor(inkEAnchor.CenterRight);
        footerTag.SetAnchorPoint(new Vector2(1.0, 0.5));
        footerTag.SetHorizontalAlignment(textHorizontalAlignment.Right);
        footerTag.SetMargin(new inkMargin(0.0, 0.0, 36.0, 0.0));
        footerTag.SetTintColor(new HDRColor(0.18, 0.72, 0.38, 0.88));
        footerTag.SetText(this.Loc(n"dc_crt_footer_tag", "SINCRONIZADO CON DIARIO > PINCHOS  ·  SOPORTE MAGNÉTICO SIN CONEXIÓN"));
        footerTag.Reparent(footerCanvas);
    }

    private final func CreateActionButton(parent: ref<inkHorizontalPanel>, btnName: CName, labelText: String, width: Float, textColor: HDRColor) -> wref<inkRectangle> {
        let btnCanvas: ref<inkCanvas> = new inkCanvas();
        btnCanvas.SetName(btnName);
        btnCanvas.SetSize(width, 54.0);
        btnCanvas.SetInteractive(true);
        btnCanvas.RegisterToCallback(n"OnRelease", this, n"OnActionButtonRelease");
        btnCanvas.Reparent(parent);

        let rim: ref<inkRectangle> = new inkRectangle();
        rim.SetAnchor(inkEAnchor.Fill);
        rim.SetTintColor(new HDRColor(textColor.Red, textColor.Green, textColor.Blue, 0.55));
        rim.Reparent(btnCanvas);

        let bg: ref<inkRectangle> = new inkRectangle();
        bg.SetAnchor(inkEAnchor.Fill);
        bg.SetMargin(new inkMargin(2.0, 2.0, 2.0, 2.0));
        bg.SetTintColor(new HDRColor(0.015, 0.055, 0.032, 0.92));
        bg.Reparent(btnCanvas);

        let txt: ref<inkText> = new inkText();
        txt.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        txt.SetFontStyle(n"Bold");
        txt.SetFontSize(23);
        txt.SetAnchor(inkEAnchor.Centered);
        txt.SetAnchorPoint(new Vector2(0.5, 0.5));
        txt.SetHorizontalAlignment(textHorizontalAlignment.Center);
        txt.SetTintColor(textColor);
        txt.SetText(labelText);
        txt.Reparent(btnCanvas);

        return bg;
    }

    protected cb func OnInitialize() {
        super.OnInitialize();
        this.RefreshDisplay();
    }

    protected cb func OnShown() {
        super.OnShown();
        this.m_inputArmed = true;
    }

    protected cb func OnHidden() {
        super.OnHidden();
        this.NotifySystemClosed();
    }

    protected cb func OnDetach() {
        this.NotifySystemClosed();
        super.OnDetach();
    }

    private final func NotifySystemClosed() -> Void {
        if IsDefined(this.m_scanlineProxy) {
            this.m_scanlineProxy.Stop();
            this.m_scanlineProxy = null;
        }
        if !this.m_notifiedClose {
            this.m_notifiedClose = true;
            if IsDefined(this.m_sys) {
                this.m_sys.OnCrtArchiveClosed();
            }
        }
    }

    protected cb func OnGlobalReleaseInput(evt: ref<inkPointerEvent>) -> Bool {
        if !this.IsTopPopup() || evt.IsHandled() {
            return false;
        }
        if evt.IsAction(n"cancel") || evt.IsAction(n"close_popup") || evt.IsAction(n"OpenPauseMenu") {
            this.PlaySound(n"Button", n"OnPress");
            this.Close();
            evt.Handle();
            return true;
        }
        if evt.IsAction(n"popup_moveUp") || evt.IsAction(n"UI_MoveUp") || evt.IsAction(n"up_button") {
            this.m_selectedIndex = this.m_selectedIndex <= 1 ? 22 : (this.m_selectedIndex - 1);
            this.m_currentPage = 1;
            this.RefreshDisplay();
            this.PlaySound(n"Button", n"OnHover");
            evt.Handle();
            return true;
        }
        if evt.IsAction(n"popup_moveDown") || evt.IsAction(n"UI_MoveDown") || evt.IsAction(n"down_button") {
            this.m_selectedIndex = this.m_selectedIndex >= 22 ? 1 : (this.m_selectedIndex + 1);
            this.m_currentPage = 1;
            this.RefreshDisplay();
            this.PlaySound(n"Button", n"OnHover");
            evt.Handle();
            return true;
        }
        if evt.IsAction(n"popup_moveLeft") || evt.IsAction(n"popup_prior") || evt.IsAction(n"prior_menu") || evt.IsAction(n"left_button") || evt.IsAction(n"UI_MoveLeft") {
            if this.m_currentPage > 1 {
                this.m_currentPage = 1;
                this.RefreshDisplay();
                this.PlaySound(n"Button", n"OnHover");
            }
            evt.Handle();
            return true;
        }
        if evt.IsAction(n"popup_moveRight") || evt.IsAction(n"popup_next") || evt.IsAction(n"next_menu") || evt.IsAction(n"right_button") || evt.IsAction(n"UI_MoveRight") {
            if this.m_currentPage < 2 {
                this.m_currentPage = 2;
                this.RefreshDisplay();
                this.PlaySound(n"Button", n"OnHover");
            }
            evt.Handle();
            return true;
        }
        if evt.IsAction(n"proceed") || evt.IsAction(n"proceed_popup") || evt.IsAction(n"one_click_confirm") || evt.IsAction(n"UI_Apply") {
            if this.m_inputArmed {
                this.m_currentPage = this.m_currentPage == 1 ? 2 : 1;
                this.RefreshDisplay();
                this.PlaySound(n"Button", n"OnPress");
            }
            evt.Handle();
            return true;
        }
        return false;
    }

    protected cb func OnRowRelease(evt: ref<inkPointerEvent>) -> Bool {
        if !evt.IsAction(n"click") {
            return false;
        }
        let target: wref<inkWidget> = evt.GetCurrentTarget();
        if !IsDefined(target) {
            return false;
        }
        let wName: CName = target.GetName();
        let i: Int32 = 1;
        while i <= 22 {
            if Equals(wName, StringToName("dc_row_" + IntToString(i))) {
                this.m_selectedIndex = i;
                this.m_currentPage = 1;
                this.RefreshDisplay();
                this.PlaySound(n"Button", n"OnPress");
                evt.Handle();
                return true;
            }
            i += 1;
        }
        return false;
    }

    protected cb func OnActionButtonRelease(evt: ref<inkPointerEvent>) -> Bool {
        if !evt.IsAction(n"click") {
            return false;
        }
        let target: wref<inkWidget> = evt.GetCurrentTarget();
        if !IsDefined(target) {
            return false;
        }
        let wName: CName = target.GetName();
        if Equals(wName, n"dc_btn_prev") {
            this.m_currentPage = 1;
            this.RefreshDisplay();
            this.PlaySound(n"Button", n"OnPress");
            evt.Handle();
            return true;
        }
        if Equals(wName, n"dc_btn_next") {
            this.m_currentPage = 2;
            this.RefreshDisplay();
            this.PlaySound(n"Button", n"OnPress");
            evt.Handle();
            return true;
        }
        if Equals(wName, n"dc_btn_close") {
            this.PlaySound(n"Button", n"OnPress");
            this.Close();
            evt.Handle();
            return true;
        }
        return false;
    }

    private final func Loc(key: CName, fallback: String) -> String {
        if IsDefined(this.m_sys) {
            return this.m_sys.GetLoc(key, fallback);
        }
        return fallback;
    }

    private final func RefreshDisplay() -> Void {
        if !IsDefined(this.m_sys) {
            return;
        }
        let unlockedCount: Int32 = 0;
        let selTitle: String = "";
        let selMeta: String = "";
        let selP1: String = "";
        let selP2: String = "";
        let selUnlocked: Bool = false;

        let i: Int32 = 1;
        while i <= 22 {
            let fLabel: String = "";
            let dTitle: String = "";
            let dMeta: String = "";
            let dP1: String = "";
            let dP2: String = "";
            let dUnlocked: Bool = false;
            this.m_sys.GetArchiveDocData(i, fLabel, dTitle, dMeta, dP1, dP2, dUnlocked);
            if dUnlocked {
                unlockedCount += 1;
            }
            let idx: Int32 = i - 1;
            let isSel: Bool = i == this.m_selectedIndex;
            if isSel {
                selTitle = dTitle;
                selMeta = dMeta;
                selP1 = dP1;
                selP2 = dP2;
                selUnlocked = dUnlocked;
            }

            if idx < ArraySize(this.m_rowBgs) && IsDefined(this.m_rowBgs[idx]) {
                if isSel {
                    this.m_rowBgs[idx].SetTintColor(new HDRColor(0.06, 0.24, 0.12, 0.96));
                } else if dUnlocked {
                    this.m_rowBgs[idx].SetTintColor(new HDRColor(0.015, 0.045, 0.024, 0.72));
                } else {
                    this.m_rowBgs[idx].SetTintColor(new HDRColor(0.010, 0.024, 0.016, 0.55));
                }
            }
            if idx < ArraySize(this.m_rowPips) && IsDefined(this.m_rowPips[idx]) {
                if isSel {
                    this.m_rowPips[idx].SetTintColor(new HDRColor(0.96, 0.68, 0.16, 1.0));
                } else {
                    this.m_rowPips[idx].SetTintColor(new HDRColor(0.18, 0.62, 0.34, 0.0));
                }
            }
            if idx < ArraySize(this.m_rowTexts) && IsDefined(this.m_rowTexts[idx]) {
                if dUnlocked {
                    this.m_rowTexts[idx].SetText(fLabel);
                    if isSel {
                        this.m_rowTexts[idx].SetTintColor(new HDRColor(0.84, 1.00, 0.88, 1.0));
                    } else {
                        this.m_rowTexts[idx].SetTintColor(new HDRColor(0.24, 0.90, 0.48, 0.95));
                    }
                } else {
                    let prefix: String = i < 10 ? ("0" + IntToString(i)) : IntToString(i);
                    this.m_rowTexts[idx].SetText(prefix + " // " + this.Loc(n"dc_crt_row_locked", "[BLOQUEADO]"));
                    if isSel {
                        this.m_rowTexts[idx].SetTintColor(new HDRColor(0.96, 0.68, 0.16, 0.80));
                    } else {
                        this.m_rowTexts[idx].SetTintColor(new HDRColor(0.14, 0.36, 0.22, 0.65));
                    }
                }
            }
            i += 1;
        }

        if IsDefined(this.m_progressText) {
            let countStr: String = unlockedCount < 10 ? ("0" + IntToString(unlockedCount)) : IntToString(unlockedCount);
            this.m_progressText.SetText("[OFF-GRID 1984]   " + countStr + " / 22");
        }

        if selUnlocked {
            if IsDefined(this.m_docTitleText) {
                this.m_docTitleText.SetTintColor(new HDRColor(0.32, 1.00, 0.56, 1.0));
                this.m_docTitleText.SetText(selTitle);
            }
            if IsDefined(this.m_docMetaText) {
                this.m_docMetaText.SetText(selMeta);
            }
            if IsDefined(this.m_docStatusText) {
                this.m_docStatusText.SetTintColor(new HDRColor(0.24, 0.96, 0.50, 0.96));
                this.m_docStatusText.SetText(this.Loc(n"dc_crt_status_unlocked", "ESTADO: LECTURA VERIFICADA"));
            }
            if IsDefined(this.m_docBodyText) {
                this.m_docBodyText.SetTintColor(new HDRColor(0.70, 0.98, 0.80, 1.0));
                this.m_docBodyText.SetText(this.m_currentPage == 1 ? selP1 : selP2);
            }
            if IsDefined(this.m_pageText) {
                if this.m_currentPage == 1 {
                    this.m_pageText.SetText(this.Loc(n"dc_crt_page_1_of_2", "PÁGINA 1 / 2"));
                } else {
                    this.m_pageText.SetText(this.Loc(n"dc_crt_page_2_of_2", "PÁGINA 2 / 2"));
                }
            }
        } else {
            if IsDefined(this.m_docTitleText) {
                this.m_docTitleText.SetTintColor(new HDRColor(0.96, 0.68, 0.16, 0.95));
                this.m_docTitleText.SetText(this.Loc(n"dc_crt_locked_title", "[BLOQUEO MAGNÉTICO // PISTA AÚN SELLADA]"));
            }
            if IsDefined(this.m_docMetaText) {
                this.m_docMetaText.SetText(this.Loc(n"dc_crt_locked_meta", "PISTA // SECTOR MAGNÉTICO ENCRIPTADO"));
            }
            if IsDefined(this.m_docStatusText) {
                this.m_docStatusText.SetTintColor(new HDRColor(0.96, 0.42, 0.24, 0.90));
                this.m_docStatusText.SetText(this.Loc(n"dc_crt_status_locked", "ESTADO: PISTA SELLADA"));
            }
            if IsDefined(this.m_docBodyText) {
                this.m_docBodyText.SetTintColor(new HDRColor(0.45, 0.72, 0.54, 0.88));
                this.m_docBodyText.SetText(this.Loc(n"dc_crt_locked_body", "Este sector magnético de la cinta 1986-X sigue encriptado. Sigue avanzando por Dársena Gris, sobrevive a sus emboscadas o examina los terminales CRT e informes locales para desbloquear este expediente."));
            }
            if IsDefined(this.m_pageText) {
                this.m_pageText.SetText("--- / ---");
            }
        }

        if IsDefined(this.m_prevPageBtnBg) {
            if this.m_currentPage == 1 {
                this.m_prevPageBtnBg.SetTintColor(new HDRColor(0.05, 0.20, 0.11, 0.96));
            } else {
                this.m_prevPageBtnBg.SetTintColor(new HDRColor(0.015, 0.055, 0.032, 0.88));
            }
        }
        if IsDefined(this.m_nextPageBtnBg) {
            if this.m_currentPage == 2 {
                this.m_nextPageBtnBg.SetTintColor(new HDRColor(0.05, 0.20, 0.11, 0.96));
            } else {
                this.m_nextPageBtnBg.SetTintColor(new HDRColor(0.015, 0.055, 0.032, 0.88));
            }
        }
    }
}
