-- Canal Muerto / Dead Channel — Panel de Estudio CET / CET Studio Panel (v2.1.1)

local DeadChannelUI = {
    overlayOpen = false,
    showPanel = true,
    lang = "en",
    manualLang = nil,
    labTextEs = "Esperando lectura de Lab...",
    labTextEn = "Waiting for Lab readout...",
    lastPoll = 0.0,
    customStatus = nil,
}

local function L(es, en)
    if DeadChannelUI.lang == "en" then
        return en
    end
    return es
end

local function refreshAutoLang(sys)
    if DeadChannelUI.manualLang ~= nil then
        DeadChannelUI.lang = DeadChannelUI.manualLang
        return
    end
    if sys and sys.IsEnglishUi then
        local ok, isEn = pcall(function() return sys:IsEnglishUi() end)
        if ok and isEn ~= nil then
            DeadChannelUI.lang = isEn and "en" or "es"
        end
    end
end

local function setStatus(es, en)
    DeadChannelUI.customStatus = L(es, en)
end

local function getStatusText()
    if DeadChannelUI.customStatus ~= nil then
        return DeadChannelUI.customStatus
    end
    return L(
        "v2.0.0 lista — Edición Narrativa Clarificada (Narrador Noir + Diálogos ampliados + Actos I–IV).",
        "v2.0.0 ready — Clarified Narrative Edition (Noir Narrator + Expanded Dialogues + Acts I–IV)."
    )
end

local function withSystem(fn)
    if not Game or not Game.GetScriptableSystemsContainer then
        setStatus("Error: Juego aun no inicializado.", "Error: Game not initialized yet.")
        return
    end
    local sys = Game.GetScriptableSystemsContainer():Get("DeadChannel.DeadChannelSystem")
    if not sys then
        setStatus("Error: DeadChannel.DeadChannelSystem no esta cargado.", "Error: DeadChannel.DeadChannelSystem is not loaded.")
        return
    end
    refreshAutoLang(sys)
    fn(sys)
end

registerHotkey("dc_toggle_panel", "Show/Hide Dead Channel Studio Panel (v1.1.0)", function()
    DeadChannelUI.showPanel = not DeadChannelUI.showPanel
end)

registerForEvent("onInit", function()
    print("[DeadChannel] CET Studio Panel v1.1.0 initialized (visible in CET overlay; optional hotkey 'dc_toggle_panel').")
end)

registerForEvent("onOverlayOpen", function()
    DeadChannelUI.overlayOpen = true
    DeadChannelUI.lastPoll = 0.0
end)

registerForEvent("onOverlayClose", function()
    DeadChannelUI.overlayOpen = false
end)

registerForEvent("onDraw", function()
    if not DeadChannelUI.overlayOpen or not DeadChannelUI.showPanel then
        return
    end

    local now = os.clock()
    if (now - DeadChannelUI.lastPoll) >= 0.50 then
        DeadChannelUI.lastPoll = now
        if Game and Game.GetScriptableSystemsContainer then
            local sys = Game.GetScriptableSystemsContainer():Get("DeadChannel.DeadChannelSystem")
            if sys then
                refreshAutoLang(sys)
                if sys.LabGetStatusText then
                    local txt = tostring(sys:LabGetStatusText())
                    DeadChannelUI.labTextEs = txt
                    DeadChannelUI.labTextEn = txt
                end
            end
        end
    end

    local cond = ImGuiCond and ImGuiCond.FirstUseEver or 4
    ImGui.SetNextWindowPos(540, 60, cond)
    local open, keepOpen = ImGui.Begin("Dead Channel / Canal Muerto — Studio (v1.1.0)", DeadChannelUI.showPanel, ImGuiWindowFlags.AlwaysAutoResize)
    if keepOpen == false then
        DeadChannelUI.showPanel = false
    end
    if open then
        ImGui.Text(L(
            "Canal Muerto v1.1.0 — Obra Completa (Actos I–IV + 3 Finales RPG)",
            "Dead Channel v1.1.0 — Complete Story (Acts I–IV + 3 RPG Endings)"
        ))
        ImGui.SameLine()
        if ImGui.Button(L("UI: ES [Cambiar a EN]", "UI: EN [Switch to ES]")) then
            local nextLang = (DeadChannelUI.lang == "en") and "es" or "en"
            DeadChannelUI.manualLang = nextLang
            DeadChannelUI.lang = nextLang
            DeadChannelUI.customStatus = nil
        end
        ImGui.Separator()

        if Game and Game.GetQuestsSystem then
            local qs = Game.GetQuestsSystem()
            local inW = qs:GetFact("dc_in_world")
            local loc = qs:GetFact("dc_location")
            local p0s = qs:GetFact("dc_act00_stage")
            local p0d = qs:GetFact("dc_p0_done")
            local a1s = qs:GetFact("dc_act01_stage")
            local a1d = qs:GetFact("dc_act01_done")
            local a2s = qs:GetFact("dc_act02_stage")
            local a2d = qs:GetFact("dc_act02_done")
            local a3s = qs:GetFact("dc_act03_stage")
            local a3d = qs:GetFact("dc_act03_done")
            local a4s = qs:GetFact("dc_act04_stage")
            local a4d = qs:GetFact("dc_act04_done")
            local endId = qs:GetFact("dc_act04_ending")
            ImGui.Text(string.format(
                L(
                    "Mundo: in=%d loc=%d | P0:%d(%d) A1:%d(%d) A2:%d(%d) A3:%d(%d) A4:%d(%d) Fin:%d",
                    "World: in=%d loc=%d | P0:%d(%d) A1:%d(%d) A2:%d(%d) A3:%d(%d) A4:%d(%d) End:%d"
                ),
                inW, loc, p0s, p0d, a1s, a1d, a2s, a2d, a3s, a3d, a4s, a4d, endId
            ))
        end
        if Game and Game.GetScriptableSystemsContainer then
            local sys = Game.GetScriptableSystemsContainer():Get("DeadChannel.DeadChannelSystem")
            if sys and sys.GetDebugSummary then
                ImGui.Text(L("Estado: ", "State: ") .. tostring(sys:GetDebugSummary()))
            end
        end

        ImGui.Separator()
        ImGui.Text(L("Fase 0 (Vertical Slice):", "Phase 0 (Vertical Slice):"))
        if ImGui.Button(L("Ir a Kabuki (1986-X)", "Go to Kabuki (1986-X)")) then
            withSystem(function(sys)
                sys:TeleportToKabukiBridge()
                setStatus("Teletransportado al Archivo 1986-X en Kabuki.", "Teleported to the 1986-X Archive in Kabuki.")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Darsena Gris", "Grey Dock")) then
            withSystem(function(sys)
                sys:TeleportToGreyDock()
                setStatus("Teletransportado al callejon de Darsena Gris.", "Teleported to the Grey Dock alley.")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Ataud 44", "Coffin 44")) then
            withSystem(function(sys)
                sys:TeleportToCoffin44()
                setStatus("Teletransportado frente a Ataud 44.", "Teleported in front of Coffin 44.")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("La Rejilla", "The Grid")) then
            withSystem(function(sys)
                sys:TeleportToGridTestRoom()
                setStatus("Teletransportado a La Rejilla.", "Teleported to The Grid.")
            end)
        end

        ImGui.Separator()
        ImGui.Text(L("Fase 1 — Acto I Completo (Darsena Gris):", "Phase 1 — Full Act I (Grey Dock):"))
        if ImGui.Button(L("Entrar Acto I (Cabinas)", "Start Act I (Payphones)")) then
            withSystem(function(sys)
                sys:StartOrJumpAct1()
                setStatus("Acto I iniciado en Darsena Gris.", "Act I started in Grey Dock.")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("El Faro Roto", "Broken Beacon")) then
            withSystem(function(sys)
                sys:TeleportToBrokenBeacon()
                setStatus("Teletransportado al Bar El Faro Roto (Vasko y Sable).", "Teleported to The Broken Beacon Bar (Vasko & Sable).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Callejon Trasero", "Back Freight Alley")) then
            withSystem(function(sys)
                sys:TeleportToBackAlley()
                setStatus("Teletransportado al patio trasero (rele de cobre y emboscada).", "Teleported to the back freight yard (copper relay & ambush).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Clinica Koga", "Koga's Clinic")) then
            withSystem(function(sys)
                sys:TeleportToNerveClinic()
                setStatus("Teletransportado a la Clinica Subterranea (Koga y Mercer).", "Teleported to the Underground Clinic (Dr. Koga & Mercer).")
            end)
        end

        ImGui.Separator()
        ImGui.Text(L("Fase 2 — Acto II: La Piramide Sensora (Base Game 2.x):", "Phase 2 — Act II: The Sensora Pyramid (Base Game 2.x):"))
        if ImGui.Button(L("Iniciar Acto II", "Start Act II")) then
            withSystem(function(sys)
                sys:StartOrJumpAct2()
                setStatus("Acto II iniciado en la Sala Tecnica de la Piramide Sensora.", "Act II started in the Sensora Pyramid Technical Room.")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Sala Control", "Control Room")) then
            withSystem(function(sys)
                sys:TeleportToSensoraControl()
                setStatus("Teletransportado a Sala Control Sensora (loc 7).", "Teleported to Sensora Control Room (loc 7).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Galeria Seguridad", "Security Gallery")) then
            withSystem(function(sys)
                sys:TeleportToSensoraHall()
                setStatus("Teletransportado a Galeria Seguridad Sensora (loc 8).", "Teleported to Sensora Security Gallery (loc 8).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Boveda Hex", "Hex Cryo Vault")) then
            withSystem(function(sys)
                sys:TeleportToSensoraVault()
                setStatus("Teletransportado a Boveda Criogenica Sensora (loc 9).", "Teleported to Sensora Cryogenic Vault (loc 9).")
            end)
        end
        if ImGui.Button(L("Alternar Visor SimStim", "Toggle SimStim HUD")) then
            withSystem(function(sys)
                sys:ToggleSimStimHudLab()
                setStatus("Visibilidad de monitor SimStim 440x440 alternada.", "Toggled SimStim 440x440 monitor visibility.")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Reiniciar Acto II", "Reset Act II")) then
            withSystem(function(sys)
                sys:ResetAct2()
                setStatus("Acto II reiniciado limpiamente (conserva Acto I).", "Act II cleanly reset (preserves Act I).")
            end)
        end

        ImGui.Separator()
        ImGui.Text(L("Fase 3 — Acto III: Aguja Solsticio y Villa Marfil (Base Game 2.x):", "Phase 3 — Act III: Solstice Spire & Ivory Villa (Base Game 2.x):"))
        if ImGui.Button(L("Iniciar Acto III", "Start Act III")) then
            withSystem(function(sys)
                sys:StartOrJumpAct3()
                setStatus("Acto III iniciado en la Aguja Orbital Solsticio (loc 10).", "Act III started at Solstice Orbital Spire (loc 10).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Aguja Solsticio", "Solstice Spire")) then
            withSystem(function(sys)
                sys:TeleportToOrbitalSpire()
                setStatus("Teletransportado a la Aguja Orbital Solsticio (loc 10, Z=1310.43).", "Teleported to Solstice Orbital Spire (loc 10, Z=1310.43).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Villa Marfil", "Ivory Villa")) then
            withSystem(function(sys)
                sys:TeleportToVillaMarfil()
                setStatus("Teletransportado a Villa Marfil (loc 11, Z=323.25 — Elena y Kuro).", "Teleported to Ivory Villa (loc 11, Z=323.25 — Elena & Kuro).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Reiniciar Acto III", "Reset Act III")) then
            withSystem(function(sys)
                sys:ResetAct3()
                setStatus("Acto III reiniciado limpiamente (conserva Actos I y II).", "Act III cleanly reset (preserves Acts I & II).")
            end)
        end

        ImGui.Separator()
        ImGui.Text(L("Fase 4 — Acto IV Final: La Rejilla Profunda y La Orilla de Ceniza:", "Phase 4 — Act IV Finale: The Deep Grid & The Ash Shore:"))
        if ImGui.Button(L("Iniciar Acto IV", "Start Act IV")) then
            withSystem(function(sys)
                sys:StartOrJumpAct4()
                setStatus("Acto IV iniciado en La Rejilla Profunda (loc 12).", "Act IV started in The Deep Grid (loc 12).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Rejilla Profunda", "Deep Grid")) then
            withSystem(function(sys)
                sys:TeleportToDeepGrid()
                setStatus("Teletransportado a La Rejilla Profunda (loc 12, Z=-480).", "Teleported to The Deep Grid (loc 12, Z=-480).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Orilla de Ceniza", "Ash Shore")) then
            withSystem(function(sys)
                sys:TeleportToAshShore()
                setStatus("Teletransportado a La Orilla de Ceniza (loc 13 — Clara y Mnemos).", "Teleported to The Ash Shore (loc 13 — Clara & Mnemos).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Reiniciar Acto IV", "Reset Act IV")) then
            withSystem(function(sys)
                sys:ResetAct4()
                setStatus("Acto IV reiniciado limpiamente (conserva Actos I–III).", "Act IV cleanly reset (preserves Acts I–III).")
            end)
        end

        ImGui.Separator()
        ImGui.Text(L("Laboratorio: NPCs y Workspots", "Workspot & NPC Lab"))
        if ImGui.Button(L("Ir al Bar (Vasko + Sable)", "Go to Bar (Vasko + Sable)")) then
            withSystem(function(sys)
                local out = tostring(sys:LabTeleportToBar())
                DeadChannelUI.customStatus = out
                DeadChannelUI.lastPoll = 0.0
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Ir a la Clinica (Solo Koga + Silla)", "Go to Clinic (Koga + Chair)")) then
            withSystem(function(sys)
                local out = tostring(sys:LabTeleportToClinic())
                DeadChannelUI.customStatus = out
                DeadChannelUI.lastPoll = 0.0
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Sala Mercer (loc 6)", "Mercer Room (loc 6)")) then
            withSystem(function(sys)
                local out = tostring(sys:LabTeleportToMercerRoom())
                DeadChannelUI.customStatus = out
                DeadChannelUI.lastPoll = 0.0
            end)
        end
        if ImGui.Button(L("Sentar / Levantar V (Silla Quirurgica)", "Sit / Stand V (Surgical Chair)")) then
            withSystem(function(sys)
                local out = tostring(sys:LabTogglePlayerChair())
                DeadChannelUI.customStatus = out
                DeadChannelUI.lastPoll = 0.0
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Re-anclar Workspots", "Re-anchor Workspots")) then
            withSystem(function(sys)
                local out = tostring(sys:LabRemountWorkspots())
                DeadChannelUI.customStatus = out
                DeadChannelUI.lastPoll = 0.0
            end)
        end

        ImGui.TextWrapped(L(DeadChannelUI.labTextEs, DeadChannelUI.labTextEn))

        ImGui.Separator()
        if ImGui.Button(L("Reiniciar Acto I", "Reset Act I")) then
            withSystem(function(sys)
                sys:ResetAct1()
                setStatus("Acto I reiniciado limpiamente (conserva Fase 0).", "Act I cleanly reset (preserves Phase 0).")
            end)
        end
        ImGui.SameLine()
        if ImGui.Button(L("Reiniciar Todo (Actos 0–IV)", "Reset All (Acts 0–IV)")) then
            withSystem(function(sys)
                sys:ResetPhase0()
                setStatus("Progreso completo de Canal Muerto reiniciado.", "All Dead Channel progress cleanly reset.")
            end)
        end

        ImGui.Separator()
        ImGui.TextWrapped(getStatusText())
    end
    ImGui.End()
end)
