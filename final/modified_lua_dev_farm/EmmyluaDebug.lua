---@diagnostic disable: undefined-global
---@diagnostic disable: lowercase-global
---@diagnostic disable: duplicate-set-field
-- EmmyluaDebug.lua
-- Bắt buộc phải có để Main.lua gọi không bị lỗi
EmmyluaDebug = {}
_G.Mod_IsAdmin = true
_G.Mod_IsDev = true
_G.Mod_ExecBtn_Visible = true -- [MOD FEATURE]: bật lại nút EXEC (chạy input.luac test) trên bản Farm

-- #########################################################################
-- #                                                                       #
-- #   [MOD FEATURE]: CẤU HÌNH FARM KC - MÃ MỜI RỒNG VÀNG                  #
-- #   >>> ANH CHỈ CẦN SỬA TRONG KHỐI NÀY, KHÔNG ĐỘNG CHỖ KHÁC <<<         #
-- #                                                                       #
-- #########################################################################
_G.FarmKc_Config = {

    -- ===== 1. ĐỊA CHỈ WEB (BẮT BUỘC SỬA) =================================
    -- Ví dụ: "http://192.168.1.10:3000"  hoặc  "https://web.cuaanh.com"
    -- KHÔNG có dấu / ở cuối.
    BaseUrl = "http://test.guntop.net",

    -- ===== 2. CHUỖI BÍ MẬT KÝ (phải GIỐNG HỆT FARM_SECRET_SALT bên web) ==
    Salt = "MUVH_FARM_KC_SALT_2026_XOAI",

    -- ===== 3. BẬT / TẮT =================================================
    -- false = KHÔNG gọi web lần nào (an toàn khi chưa có địa chỉ web)
    Enabled = true,

    -- ===== 4. CÁC THAM SỐ THỜI GIAN (giây) ==============================
    HttpTimeout      = 10,   -- chờ web trả lời tối đa
    WaitVerifyData   = 10,   -- chờ game đẩy dữ liệu mã mời
    WaitGenCode      = 10,   -- chờ sau khi bấm [Tạo mã]
    WaitVerifyResult = 10,   -- chờ sau khi bấm [Xác minh]
    LeaseMinutes     = 10,   -- khớp với web (chỉ để hiển thị)

    -- ===== 5. HẾT DANH SÁCH ACC =========================================
    -- [MOD FEATURE]: MOD cho khach tu cay -> xong dung so acc da dat la DUNG.
    -- Quay vong se chay lai chinh nhung acc vua cay (khach dat 1 acc ma bot
    -- cay di cay lai mai). Bat lai chi khi muon bot chay khong ngung nghi.
    LoopWhenDone     = false, -- true = quay vòng lại acc đầu
    LoopRestMinutes  = 10,   -- nghỉ bao nhiêu phút rồi quay vòng

    -- ===== 6. ĐƯỜNG DẪN API (KHÔNG CẦN SỬA) =============================
    Api = {
        GetInviter    = "/api/v1/farm/inviter",
        ReportInviter = "/api/v1/farm/inviter/report",
        ClaimCode     = "/api/v1/farm/invite/claim",
        ReportResult  = "/api/v1/farm/invite/result",
        -- [MOD FEATURE]: FARM KC - CONG VIEC DUOC GIAO (job)
        Jobs          = "/api/v1/farm/jobs",
        JobAccounts   = "/api/v1/farm/job-accounts",
        JobHeartbeat  = "/api/v1/farm/job-heartbeat",
        JobClaim      = "/api/v1/farm/job-claim",
        -- [MOD FEATURE]: khoa O MUC TAI KHOAN (khong khoa ca may chu)
        LeaseClaim    = "/api/v1/farm/lease-claim",
        LeaseKeep     = "/api/v1/farm/lease-keep",
        -- [MOD FEATURE]: FARM KC - bao acc loi khong chay duoc (server day...)
        AccountError  = "/api/v1/farm/account-error",
    },

    -- ===== 7. ID TIỀN TỆ (đã xác nhận trong game, KHÔNG SỬA) ============
    CoinUnboundGold    = 1000020,  -- Vàng KHÔNG khóa
    CoinUnboundDiamond = 1000030,  -- KC KHÔNG khóa
    -- Kim Phiếu = VẬT PHẨM TRONG TÚI (không nằm ở bảng tiền tệ).
    -- Đã xác minh 2026-11-18 bằng GetBoxItemTbl của 3 gift mốc mời:
    --   6600001 -> itemId 1000250 x5.000
    --   6600002 -> itemId 1000250 x10.000
    --   6600003 -> itemId 1000250 x15.000
    ItemGoldVoucher    = 1000250,

    -- ===== 8. TỰ ĐỘNG NHẬN THƯỞNG MỐC MỜI ==============================
    -- true = acc Lv200 đủ mốc nào thì tự nhận Kim Phiếu mốc đó
    --        (trạng thái vẫn giữ COMPLETE, KHÔNG chuyển DONE)
    AutoClaimGift = true,

    -- ===== 9. TỰ ĐỘNG MUA GÓI BẰNG KIM PHIẾU =============================
    -- Mua = DÙNG vật phẩm Kim Phiếu với tham số là mã gói
    --   networkRequest.ReqUseItem(giá, <id ô Kim Phiếu>, { mã gói })
    -- Đã xác minh bằng bắt gói tin thật 2026-11-18.
    AutoBuyPack      = true,    -- false = không mua, chỉ nhận thưởng
    PackPriceVoucher = 25000,   -- giá gói tính bằng Kim Phiếu
    PackCode         = 100001,  -- mã gói "60 kim cương / 25K VND"
    PackMaxBuy       = 1,       -- mua tối đa mấy lần mỗi acc

    -- ===== 10. BỎ QUA ACC ĐÃ XONG ========================================
    -- true = trước khi đăng nhập, hỏi web xem acc đã đủ 5 người mời chưa;
    --        đủ rồi thì bỏ qua luôn, không tốn thời gian đăng nhập.
    SkipCompletedAcc = true,
}

-- Cho phép đổi địa chỉ web ngay trong game (PlayerPrefs) mà không cần build lại.
-- Nếu PlayerPrefs "Mod_Farm_ApiBaseUrl" có giá trị thì nó ĐƯỢC ƯU TIÊN.
_G.FarmKc_GetBaseUrl = function()
    local url = ""
    pcall(function()
        url = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_ApiBaseUrl", "")
    end)
    if url == nil or url == "" then
        url = _G.FarmKc_Config.BaseUrl
    end
    url = tostring(url or "")
    -- bỏ dấu / thừa ở cuối
    while string.sub(url, -1) == "/" do url = string.sub(url, 1, -2) end
    return url
end

-- Đã cấu hình xong chưa? (chưa đặt địa chỉ thì mọi lệnh gọi web sẽ bị bỏ qua)
_G.FarmKc_IsReady = function()
    if not _G.FarmKc_Config.Enabled then return false, "Chua bat (Enabled = false)" end
    local url = _G.FarmKc_GetBaseUrl()
    if url == "" or string.find(url, "CHUA_DAT_DIA_CHI", 1, true) then
        return false, "Chua dat dia chi web (BaseUrl)"
    end
    return true, url
end
-- #########################################################################
-- #                  HẾT KHỐI CẤU HÌNH FARM KC                            #
-- #########################################################################

-- =========================================================================
-- [MOD FEATURE]: KHỞI TẠO MOD & CHỐNG TẢI ĐÈ BUNDLES (ANTI-UPDATE & INIT)
-- Mô tả: Khởi tạo biến toàn cục mod, phân quyền Admin/Debug, dọn dẹp file bundle cũ.
-- =========================================================================
function EmmyluaDebug.InitEmmyluaDebug(obj)
    _G.Mod_IsAdmin = true
    _G.Mod_IsDev = true
    _G.Mod_ExecBtn_Visible = true -- [MOD FEATURE]: bật lại nút EXEC trên bản Farm

    _G.Mod_IsDebug = true
    _G.Mod_DebugMsg = function(msg)
        if _G.Mod_IsDebug then
            if _G.FloatingWordUtility then _G.FloatingWordUtility.QuickMsg(msg) end
            if _G.WriteLog then _G.WriteLog("[AutoFarm] " .. msg) end
        end
    end

    -- Xóa file update cũ và tạo thư mục giả để chặn game tải lại lua.mu2
    pcall(function()
        local Application = CS.UnityEngine.Application
        local Directory = CS.System.IO.Directory
        local File = CS.System.IO.File

        -- Xóa sạch rác
        local function DeleteDummyDir(path)
            if Directory.Exists(path) then Directory.Delete(path, true) end
            if File.Exists(path) then File.Delete(path) end
        end
        local rootDir = Application.persistentDataPath
        DeleteDummyDir(rootDir .. "/lua.mu2")
        DeleteDummyDir(rootDir .. "/bundles.txt")
        DeleteDummyDir(rootDir .. "/Bundles/lua.mu2")
        DeleteDummyDir(rootDir .. "/Bundles/bundles.txt")
        DeleteDummyDir(rootDir .. "/bundles/lua.mu2")
        DeleteDummyDir(rootDir .. "/bundles/bundles.txt")

        -- (Đã xóa Directory Blocker theo yêu cầu của user để không làm hỏng tiến trình tải Bundles.v158)
    end)
end

if _G.ModInitialized then return true end
_G.ModInitialized = true

_G.ModCallbacks = {}

-- =========================================================================
-- [MOD FEATURE]: HỆ THỐNG QUẢN LÝ TIMER & LÀM MƯỢT HỆ THỐNG
-- Mô tả: Quản lý tập trung toàn bộ Timer/Loop của Mod, hỗ trợ dọn dẹp và khởi động lại sạch sẽ.
-- =========================================================================
_G.Mod_ActiveTimers = _G.Mod_ActiveTimers or {}

_G.Mod_StopTimer = function(name)
    if not name then return end
    pcall(function()
        if _G.Mod_ActiveTimers and _G.Mod_ActiveTimers[name] then
            if _G.Timer and _G.Timer.Stop then
                _G.Timer.Stop(_G.Mod_ActiveTimers[name])
            end
            _G.Mod_ActiveTimers[name] = nil
        end
    end)
end

_G.Mod_StopAllTimers = function()
    pcall(function()
        if not _G.Mod_ActiveTimers then return end
        for k, timerObj in pairs(_G.Mod_ActiveTimers) do
            if timerObj and _G.Timer and _G.Timer.Stop then
                pcall(function() _G.Timer.Stop(timerObj) end)
            end
            _G.Mod_ActiveTimers[k] = nil
        end
    end)
end

_G.Mod_StartTrackedTimer = function(name, interval, count, callback)
    if not name or not callback then return nil end
    _G.Mod_StopTimer(name)

    local timerObj = nil
    if _G.Timer then
        if count == -1 then
            if _G.Timer.StartLoopForever then
                timerObj = _G.Timer.StartLoopForever(interval, callback)
            elseif _G.Timer.StartLoop then
                timerObj = _G.Timer.StartLoop(interval, -1, callback)
            end
        elseif count == 1 and _G.Timer.Start then
            timerObj = _G.Timer.Start(interval, callback)
        elseif _G.Timer.StartLoop then
            timerObj = _G.Timer.StartLoop(interval, count, callback)
        end
    end
    if timerObj then
        _G.Mod_ActiveTimers[name] = timerObj
    end
    return timerObj
end

_G.Mod_RestartAllBackgroundLoops = function()
    if _G.Mod_StartSmoothCameraLoop then pcall(_G.Mod_StartSmoothCameraLoop) end
    if _G.Mod_StartSpeedAnimLockLoop then pcall(_G.Mod_StartSpeedAnimLockLoop) end
    if _G.Mod_StartMainUpdateLoop then pcall(_G.Mod_StartMainUpdateLoop) end
    if _G.Mod_StartBossAutoRefreshLoop then pcall(_G.Mod_StartBossAutoRefreshLoop) end
    if _G.Mod_StartPKScanLoop then pcall(_G.Mod_StartPKScanLoop) end
    if _G.Mod_StartReturnPosLoop then pcall(_G.Mod_StartReturnPosLoop) end
    if _G.Mod_StartVisualMasterLoop then pcall(_G.Mod_StartVisualMasterLoop) end
    if _G.Mod_StartGoldenChestLoop then pcall(_G.Mod_StartGoldenChestLoop) end
end

_G.Mod_DoSystemFreshCleanup = function()
    pcall(function()
        -- 1. Dừng triệt để tất cả Timers đang chạy
        _G.Mod_StopAllTimers()

        -- 2. Xóa sạch các Cache & Trạng thái runtime của Mod
        _G.LastTeleNotifySec_Boss = {}
        _G.Mod_BossDeadState = {}
        _G.Mod_LastFoundTarget = nil
        _G.Mod_PK_TargetRole = nil
        _G.Mod_GoldenChestBatchIds = {}
        _G.Mod_GoldenChestState = "OPEN"
        _G.Mod_LastResurrectTime = 0
        _G.Mod_LastAutoPKSentTime = 0
        _G.Mod_LastPKScanTime = 0
        _G.Mod_LastKundunHPTime = 0
        _G.Mod_LastReturnPosTime = 0
        _G.LastTeleCheckSec = 0
        _G.Mod_ItemDecisionCache = {}
        _G.AutoPick_Count = 0
        _G.Mod_PickedItems = {}
        _G.Mod_ApproachTowerTargetRole = nil
        _G.Mod_PendingKcResurrectAutoFight = nil
        _G.Mod_PendingKcResurrectTime = nil

        -- Reset TargetAvatar nếu mục tiêu Me đã chết hoặc không hợp lệ
        local me = _G.RoleManager and _G.RoleManager.me
        if me then
            if me.TargetAvatar and (me.TargetAvatar.isDead or (me.TargetAvatar.hp and me.TargetAvatar.hp <= 0)) then
                if me.SetTarget then me:SetTarget(nil) else me.TargetAvatar = nil end
            end
        end

        -- 3. Khởi động lại các vòng lặp nền Mod sạch sẽ
        if _G.Mod_RestartAllBackgroundLoops then
            _G.Mod_RestartAllBackgroundLoops()
        end

        -- 4. Làm tươi tốc độ & Animation của nhân vật Me
        if me then
            if _G.Mod_LockMyAnimatorsToNormal then
                pcall(_G.Mod_LockMyAnimatorsToNormal)
            end
            if me.SetMoveSpeed then
                local base = me._modBaseMoveSpeed or (me.data and me.data.moveSpeed) or 350
                pcall(function() me:SetMoveSpeed(base, true) end)
            end
        end

        -- 5. Áp dụng lại trạng thái ẩn hiệu ứng nếu đang kích hoạt
        if _G.Mod_ApplyDisableVisualsState then
            pcall(_G.Mod_ApplyDisableVisualsState)
        end

        -- 6. Thu gom rác bộ nhớ Lua VM & Unity GC
        pcall(function() collectgarbage("collect") end)
        pcall(function() collectgarbage("collect") end)
        pcall(function()
            if CS and CS.UnityEngine and CS.UnityEngine.Resources and CS.UnityEngine.Resources.UnloadUnusedAssets then
                CS.UnityEngine.Resources.UnloadUnusedAssets()
            end
        end)
        pcall(function()
            if CS and CS.System and CS.System.GC and CS.System.GC.Collect then
                CS.System.GC.Collect()
            end
        end)

        -- 7. Cập nhật lại toàn bộ UI
        if _G.Mod_AllUIUpdaters then
            for _, upd in ipairs(_G.Mod_AllUIUpdaters) do
                pcall(upd)
            end
        end
        if _G.ModUpdateCountText then pcall(_G.ModUpdateCountText) end
        if _G.ModUpdateFloatingPKBtn then pcall(_G.ModUpdateFloatingPKBtn) end
        if _G.ModUpdateLockLabel then pcall(_G.ModUpdateLockLabel) end
        if _G.ModUpdateResurrectVisuals then pcall(_G.ModUpdateResurrectVisuals) end
        if _G.UpdateCoBanUIText then pcall(_G.UpdateCoBanUIText) end
        if _G.ModUpdateKundunUI then pcall(_G.ModUpdateKundunUI) end

        -- 8. Thông báo thành công
        if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
            _G.FloatingWordUtility.QuickMsg("[LÀM MƯỢT] Đã dọn Cache, Reset Timers & Thu gom rác hệ thống thành công!")
        end
        if _G.WriteLog then
            _G.WriteLog("[Mod System] Thực hiện Làm Mượt & Dọn dẹp hệ thống thành công.")
        end
    end)
end

-- =========================================================================
-- [MOD FEATURE]: HỆ THỐNG GHI LOG FILE & DEBUG (LOGGER SYSTEM)
-- Mô tả: Ghi log thời gian thực vào file MyModLog.txt và CS.UnityEngine.Debug.
-- =========================================================================
local function WriteLog(msg)
    -- pcall(function()
    --     local finalMsg = tostring(msg)
    --     pcall(function()
    --         if string.find(finalMsg, "%[AutoLoot") then
    --             local ms = 0
    --             if CS.UnityEngine.Time and CS.UnityEngine.Time.realtimeSinceStartup then
    --                 ms = math.floor((CS.UnityEngine.Time.realtimeSinceStartup % 1) * 1000)
    --             end
    --             local timeStr = string.format("%s.%03d", os.date("%Y-%m-%d %H:%M:%S"), ms)
    --             finalMsg = timeStr .. ": " .. finalMsg
    --         end
    --     end)

    --     local logPath = CS.UnityEngine.Application.persistentDataPath .. "/MyModLog.txt"

    --     -- Ghi bằng C# System.IO.File (100% an toàn trên Android)
    --     pcall(function()
    --         if CS.System.IO.File and CS.System.IO.File.AppendAllText then
    --             CS.System.IO.File.AppendAllText(logPath, finalMsg .. "\n")
    --         end
    --     end)

    --     -- Backup bằng Lua io.open
    --     pcall(function()
    --         local f = io.open(logPath, "a")
    --         if f then
    --             f:write(finalMsg .. "\n")
    --             f:close()
    --         end
    --     end)

    --     pcall(function()
    --         CS.UnityEngine.Debug.LogError("[MySuperMod] " .. finalMsg)
    --     end)
    -- end)
end
_G.WriteLog = WriteLog

-- WriteLog("--- BẮT ĐẦU KHỞI TẠO HOOK MOD MENU ---")

-- =========================================================================
-- [MOD FEATURE]: KHỞI TẠO CẤU HÌNH & TRẠNG THÁI MOD (MOD CONFIG & STATE INITIALIZATION)
-- Mô tả: Đọc và gán giá trị mặc định từ PlayerPrefs cho các toggle/setting của Mod.
-- =========================================================================
local function CreateModUI()
    local status, err = pcall(function()
        if _G.Mod_AutoPK_Enabled == nil then
            _G.Mod_AutoPK_Enabled = CS.UnityEngine.PlayerPrefs.GetInt(
                "Mod_AutoPK_Enabled", 0) == 1
        end
        if _G.Mod_AutoApproachTowerBoss == nil then
            _G.Mod_AutoApproachTowerBoss = CS.UnityEngine.PlayerPrefs.GetInt(
                "Mod_AutoApproachTowerBoss", 0) == 1
        end
        if _G.Mod_DisableVisuals == nil then
            pcall(function()
                _G.Mod_DisableVisuals = CS.UnityEngine.PlayerPrefs.GetInt("Mod_DisableVisuals", 0) == 1
            end)
            if _G.Mod_DisableVisuals == nil then _G.Mod_DisableVisuals = false end
        end
        _G.Mod_IsDisableVisualsActive = function()
            return (_G.Mod_DisableVisuals == true) or (_G.AutoPick_Enabled == true)
        end
        if _G.Mod_InfiniteInstance == nil then
            _G.Mod_InfiniteInstance = CS.UnityEngine.PlayerPrefs.GetInt(
                "Mod_InfiniteInstance", 0) == 1
        end
        if _G.Mod_AutoUseAngel == nil then
            _G.Mod_AutoUseAngel = CS.UnityEngine.PlayerPrefs.GetInt("Mod_AutoUseAngel", 0) ==
                1
        end
        if _G.Mod_AutoGuildPK_Enabled == nil then
            _G.Mod_AutoGuildPK_Enabled = CS.UnityEngine.PlayerPrefs.GetInt(
                "Mod_AutoGuildPK_Enabled", 0) == 1
        end
        if _G.Mod_AutoPick_KTD == nil then
            _G.Mod_AutoPick_KTD = CS.UnityEngine.PlayerPrefs.GetInt("Mod_AutoPick_KTD", 0) ==
                1
        end
        if _G.Mod_AutoRevive_KTD == nil then
            _G.Mod_AutoRevive_KTD = CS.UnityEngine.PlayerPrefs.GetInt(
                "Mod_AutoRevive_KTD", 0) == 1
        end
        if _G.Mod_ShowKundunHP == nil then
            pcall(function() _G.Mod_ShowKundunHP = CS.UnityEngine.PlayerPrefs.GetInt("Mod_ShowKundunHP", 0) == 1 end)
        end
        if _G.Mod_AutoResurrect_Enabled == nil then
            pcall(function()
                _G.Mod_AutoResurrect_Enabled = CS.UnityEngine.PlayerPrefs.GetInt(
                    "Mod_AutoResurrect_Enabled", 0) == 1
            end)
        end
        if _G.Mod_AutoResurrect_Free_Enabled == nil then
            pcall(function()
                _G.Mod_AutoResurrect_Free_Enabled = CS.UnityEngine.PlayerPrefs.GetInt(
                    "Mod_AutoResurrect_Free_Enabled", _G.Mod_AutoResurrect_Enabled and 1 or 0) == 1
            end)
        end
        if _G.Mod_AutoResurrect_Here_Enabled == nil then
            pcall(function()
                _G.Mod_AutoResurrect_Here_Enabled = CS.UnityEngine.PlayerPrefs.GetInt(
                    "Mod_AutoResurrect_Here_Enabled", 0) == 1
            end)
        end
        if _G.Mod_PKScanDelay == nil then
            pcall(function() _G.Mod_PKScanDelay = CS.UnityEngine.PlayerPrefs.GetFloat("Mod_PKScanDelay", 0.8) end)
        end
        if _G.Mod_AutoReturnPos_Enabled == nil then
            pcall(function()
                _G.Mod_AutoReturnPos_Enabled = CS.UnityEngine.PlayerPrefs.GetInt(
                    "Mod_AutoReturnPos_Enabled", 0) == 1
            end)
        end
        if _G.Mod_AutoReturnPos_Coords == nil then
            pcall(function()
                _G.Mod_AutoReturnPos_Coords = CS.UnityEngine.PlayerPrefs.GetString(
                    "Mod_AutoReturnPos_Coords", "")
            end)
        end
        if _G.Mod_AutoReturnPosDelay == nil then
            pcall(function()
                _G.Mod_AutoReturnPosDelay = CS.UnityEngine.PlayerPrefs.GetFloat("Mod_AutoReturnPosDelay",
                    1.0)
            end)
        end
        if _G.Mod_AutoReturnPos_MapId == nil then
            pcall(function()
                _G.Mod_AutoReturnPos_MapId = CS.UnityEngine.PlayerPrefs.GetInt("Mod_AutoReturnPos_MapId", 0)
            end)
        end

        -- =========================================================================
        -- [MOD FEATURE]: THỐNG KÊ SĂN BOSS & ĐI MAP ẨN (FARM STATS & PERSISTENCE)
        -- Mô tả: Lưu trữ/tải số lần đi map ẩn và số lượng boss đã tiêu diệt vào PlayerPrefs.
        -- =========================================================================
        _G.Mod_SaveFarmStats = _G.Mod_SaveFarmStats or function()
            if not _G.Mod_FarmStats then return end
            local str = "hidden:" .. tostring(_G.Mod_FarmStats.hidden or 0)
            if _G.Mod_FarmStats.bosses then
                for k, v in pairs(_G.Mod_FarmStats.bosses) do
                    str = str .. ";" .. tostring(k) .. ":" .. tostring(v)
                end
            end
            CS.UnityEngine.PlayerPrefs.SetString("Mod_FarmStatsData", str)
            CS.UnityEngine.PlayerPrefs.Save()
        end

        if not _G.Mod_FarmStats_Loaded then
            _G.Mod_FarmStats = { hidden = 0, bosses = {} }
            local str = CS.UnityEngine.PlayerPrefs.GetString("Mod_FarmStatsData", "")
            if str ~= "" then
                for p in string.gmatch(str, "([^;]+)") do
                    local kStr, vStr = string.match(p, "([^:]+):(%d+)")
                    if kStr and vStr then
                        if kStr == "hidden" then
                            _G.Mod_FarmStats.hidden = tonumber(vStr) or 0
                        else
                            local bossId = tonumber(kStr)
                            if bossId then _G.Mod_FarmStats.bosses[bossId] = tonumber(vStr) end
                        end
                    end
                end
            end
            _G.Mod_FarmStats_Loaded = true
        end

        _G.Mod_SaveAnStats = function()
            if not _G.Mod_AnStats then return end
            local todayStr = CS.System.DateTime.Now:ToString("yyyy/MM/dd")
            CS.UnityEngine.PlayerPrefs.SetString("Mod_AnStatsDate", todayStr)

            local pairsList = {}
            for name, count in pairs(_G.Mod_AnStats) do
                table.insert(pairsList, tostring(name) .. ":" .. tostring(count))
            end
            local dataStr = table.concat(pairsList, ";")
            CS.UnityEngine.PlayerPrefs.SetString("Mod_AnStatsData", dataStr)
            CS.UnityEngine.PlayerPrefs.Save()
        end

        _G.Mod_LoadAnStats = function()
            local todayStr = CS.System.DateTime.Now:ToString("yyyy/MM/dd")
            local savedDate = CS.UnityEngine.PlayerPrefs.GetString("Mod_AnStatsDate", "")

            _G.Mod_AnStats = {}
            _G.Mod_AnStatsDate = todayStr

            if savedDate == todayStr then
                local dataStr = CS.UnityEngine.PlayerPrefs.GetString("Mod_AnStatsData", "")
                if dataStr ~= "" then
                    for p in string.gmatch(dataStr, "([^;]+)") do
                        local kStr, vStr = string.match(p, "([^:]+):(%d+)")
                        if kStr and vStr then
                            _G.Mod_AnStats[kStr] = tonumber(vStr) or 0
                        end
                    end
                end
            end
        end

        if not _G.Mod_AnStats_Loaded then
            _G.Mod_LoadAnStats()
            _G.Mod_AnStats_Loaded = true
        end

        -- =========================================================================
        -- [MOD FEATURE]: ĐỒNG BỘ TRẠNG THÁI BOSS TỪ SERVER (BOSS STATE EVENT REGISTRY)
        -- Mô tả: Lắng nghe các sự kiện Server gửi về để cập nhật bảng Mod_BossStateMap và refresh UI.
        -- =========================================================================
        _G.Mod_BossStateMap = _G.Mod_BossStateMap or {}

        if _G.EventManager and _G.Event then
            pcall(function()
                if _G.Event.Map_MonsterAllState and not _G.Mod_Hooked_MonsterAllState then
                    _G.Mod_Hooked_MonsterAllState = true
                    _G.EventManager.Regist(_G.Event.Map_MonsterAllState, function(_, msg)
                        if msg and msg.list then
                            for _, mon in ipairs(msg.list) do
                                if mon and mon.id then
                                    _G.Mod_BossStateMap[mon.id] = (mon.state == 0 and 1 or 0)
                                end
                            end
                        end
                        if _G.UpdateBossWatchUIText then pcall(_G.UpdateBossWatchUIText) end
                    end, "Mod_MonsterAllState")
                end
                if _G.Event.Map_MonsterStateChange and not _G.Mod_Hooked_MonsterStateChange then
                    _G.Mod_Hooked_MonsterStateChange = true
                    _G.EventManager.Regist(_G.Event.Map_MonsterStateChange, function(_, msg)
                        if msg and msg.id then
                            _G.Mod_BossStateMap[msg.id] = (msg.state == 0 and 1 or 0)
                        end
                        if _G.UpdateBossWatchUIText then pcall(_G.UpdateBossWatchUIText) end
                    end, "Mod_MonsterStateChange")
                end
                if _G.Event.Map_BossAndElite and not _G.Mod_Hooked_MapBossAndElite then
                    _G.Mod_Hooked_MapBossAndElite = true
                    _G.EventManager.Regist(_G.Event.Map_BossAndElite, function(_, msg)
                        if msg and msg.list then
                            for _, mon in ipairs(msg.list) do
                                if mon and mon.id then
                                    _G.Mod_BossStateMap[mon.id] = (mon.state == 0 and 1 or 0)
                                end
                            end
                        end
                        if _G.UpdateBossWatchUIText then pcall(_G.UpdateBossWatchUIText) end
                    end, "Mod_MapBossAndElite")
                end
                if _G.Event.Scene_SceneBossCount and not _G.Mod_Hooked_SceneBossCount then
                    _G.Mod_Hooked_SceneBossCount = true
                    _G.EventManager.Regist(_G.Event.Scene_SceneBossCount, function()
                        if _G.UpdateBossWatchUIText then pcall(_G.UpdateBossWatchUIText) end
                        if _G.ModUpdateCountText then pcall(_G.ModUpdateCountText) end
                        if _G.ModUpdateKundunUI then pcall(_G.ModUpdateKundunUI) end
                    end, "Mod_SceneBossCount")
                end
            end)
        end

        if _G.PathFinderManager and not _G.Mod_Hooked_JumpMapToMoveToPos then
            _G.Mod_Hooked_JumpMapToMoveToPos = true
            local old_JumpMapToMoveToPos = _G.PathFinderManager.JumpMapToMoveToPos
            _G.PathFinderManager.JumpMapToMoveToPos = function(groupId, pos, transferId, line, param, purpose, OnArrive, range, isStopTask)
                pcall(function()
                    if _G.PathFinderManager and _G.PathFinderManager.ResetData then
                        _G.PathFinderManager.ResetData()
                    end
                end)
                return old_JumpMapToMoveToPos(groupId, pos, transferId, line, param, purpose, OnArrive, range, isStopTask)
            end
        end

        -- =========================================================================
        -- [MOD FEATURE]: TỌA ĐỘ SPAWN & VỊ TRÍ BOSS (BOSS SPAWN POSITIONS)
        -- Mô tả: Tra cứu danh sách tọa độ boss theo ID và ID bản đồ từ cấu hình game.
        -- =========================================================================
        _G.GetAllBossPositions = function(bossId, mapId)
            if not bossId then return {} end
            local positions = {}
            local addedMap = {}
            local function AddPos(px, py)
                if px and py then
                    local key = math.floor(px) .. "_" .. math.floor(py)
                    if not addedMap[key] then
                        addedMap[key] = true
                        table.insert(positions, { x = px, y = py })
                    end
                end
            end

            pcall(function()
                if _G.SceneData and _G.SceneData.bossPosDataList then
                    for _, v in pairs(_G.SceneData.bossPosDataList) do
                        if (v.Param == bossId or tonumber(v.Param) == tonumber(bossId)) and v.position then
                            local parts = string.split(v.position, "#")
                            if #parts >= 2 then
                                AddPos(tonumber(parts[1]), tonumber(parts[2]))
                            end
                        end
                    end
                end
                if #positions == 0 and _G.ConfigManager and _G.ConfigManager.FindConfigs and mapId then
                    local list = _G.ConfigManager.FindConfigs("cfg_Map_minimap", "mid", mapId)
                    if list then
                        for _, v in pairs(list) do
                            if (v.Param == bossId or tonumber(v.Param) == tonumber(bossId)) and v.position then
                                local parts = string.split(v.position, "#")
                                if #parts >= 2 then
                                    AddPos(tonumber(parts[1]), tonumber(parts[2]))
                                end
                            end
                        end
                    end
                end
                if #positions == 0 and _G.ClientTable and _G.ClientTable.cfg_Monster_bossManager then
                    local cfg = _G.ClientTable.cfg_Monster_bossManager:TryGetValue(bossId)
                    if cfg and cfg.position then
                        local posGroups = string.split(cfg.position, "|")
                        for _, g in ipairs(posGroups) do
                            local cleanPos = string.gsub(g, "&", "")
                            local parts = string.split(cleanPos, "#")
                            if #parts >= 2 then
                                AddPos(math.abs(tonumber(parts[1]) or 0), math.abs(tonumber(parts[2]) or 0))
                            end
                        end
                    end
                end
            end)
            return positions
        end

        _G.GetAliveBossPosition = function(bossId, mapId)
            if not bossId then return nil, 0, 0 end
            local candidatePositions = {}
            local alivePositions = {}

            pcall(function()
                if _G.SceneData and _G.SceneData.bossPosDataList then
                    for _, v in pairs(_G.SceneData.bossPosDataList) do
                        if (v.Param == bossId or tonumber(v.Param) == tonumber(bossId)) and v.position then
                            local parts = string.split(v.position, "#")
                            if #parts >= 2 then
                                local px, py = tonumber(parts[1]), tonumber(parts[2])
                                if px and py then
                                    local posObj = { x = px, y = py, id = v.id }
                                    table.insert(candidatePositions, posObj)
                                    local st = _G.Mod_BossStateMap[v.id]
                                    if st == 1 then
                                        table.insert(alivePositions, posObj)
                                    end
                                end
                            end
                        end
                    end
                end
            end)

            if #alivePositions > 0 then
                if #alivePositions > 1 then
                    local meX, meY = nil, nil
                    if _G.RoleManager and _G.RoleManager.me then
                        local me = _G.RoleManager.me
                        if me.cellPos then
                            meX, meY = me.cellPos.x, me.cellPos.y
                        elseif me.serverCoord then
                            meX, meY = me.serverCoord.x, me.serverCoord.y
                        elseif me.GetPosition then
                            local p = me:GetPosition()
                            if p then meX, meY = math.floor(p.x), math.floor(p.z) end
                        elseif me.position then
                            meX, meY = math.floor(me.position.x), math.floor(me.position.z or me.position.y)
                        end
                    end
                    if meX and meY then
                        table.sort(alivePositions, function(a, b)
                            local dA = (a.x - meX) * (a.x - meX) + (a.y - meY) * (a.y - meY)
                            local dB = (b.x - meX) * (b.x - meX) + (b.y - meY) * (b.y - meY)
                            return dA < dB
                        end)
                    end
                end
                return alivePositions[1], #alivePositions, #candidatePositions
            end

            if #candidatePositions > 0 then
                return nil, 0, #candidatePositions
            end

            local all = _G.GetAllBossPositions(bossId, mapId)
            if all and #all > 0 then
                return all[1], 1, 1
            end

            return nil, 0, 0
        end

        _G.GetBossPosition = function(bossId, mapId)
            local all = _G.GetAllBossPositions(bossId, mapId)
            if all and #all > 0 then
                return all[1]
            end
            return nil
        end

        -- =========================================================================
        -- [MOD FEATURE]: QUÉT DANH SÁCH BOSS CÒN SỐNG (ALIVE BOSS SCANNER)
        -- Mô tả: Lọc và trả về danh sách Boss Huyết Lâu / Hỗn Nguyên đang xuất hiện trên map.
        -- =========================================================================
        _G.Mod_GetAliveHHBossList = function()
            local hhBosses = {}
            pcall(function()
                local mapMgr = _G.gameMgr and _G.gameMgr:GetMapManager()
                local sMonPoint = mapMgr and mapMgr:GetMapServerMonsterPoint()
                if not sMonPoint then return {} end

                local myDefense = 0
                if _G.QuickFind and _G.QuickFind.LuaMainPlayerData and _G.EAttributeType then
                    local playerAttr = _G.QuickFind.LuaMainPlayerData()
                    if playerAttr and playerAttr.TryGetAttrValue then
                        myDefense = playerAttr:TryGetAttrValue(_G.EAttributeType.monsterDamageAbsorptionShow) or 0
                    end
                end

                local list = nil
                if sMonPoint.GetMonsterPointList then
                    list = sMonPoint:GetMonsterPointList()
                end
                if (not list or #list == 0) and _G.ClientTable and _G.ClientTable.cfg_Global_globalManager then
                    local typeList = _G.ClientTable.cfg_Global_globalManager:GetMapShowMonsterTypeList()
                    if sMonPoint.GetMonsterPointListByMonsterTypeList then
                        list = sMonPoint:GetMonsterPointListByMonsterTypeList(typeList)
                    end
                end
                if not list and sMonPoint.m_monsterPointList then
                    list = sMonPoint.m_monsterPointList
                end

                if list then
                    for _, mon in pairs(list) do
                        local isHH = false
                        local hhLevel = 0
                        local hhName = ""
                        if mon.mapBuffConfigList then
                            for _, bCfg in ipairs(mon.mapBuffConfigList) do
                                if bCfg.name and string.find(bCfg.name, "Hồn Thú") then
                                    isHH = true
                                    hhLevel = tonumber(bCfg.id) or 1
                                    hhName = tostring(bCfg.name)
                                    break
                                end
                            end
                        end

                        if isHH then
                            local cfgId = mon.monsterConfigTbl and mon.monsterConfigTbl.id or mon.configId

                            local bossDefend = 0
                            if mon.monsterConfigTbl and mon.monsterConfigTbl.defend then
                                bossDefend = tonumber(mon.monsterConfigTbl.defend) or 0
                            elseif cfgId and _G.ClientTable and _G.ClientTable.cfg_Monster_bossManager then
                                local bTable = _G.ClientTable.cfg_Monster_bossManager:TryGetValue(cfgId, "id")
                                if bTable and bTable.defend then
                                    bossDefend = tonumber(bTable.defend) or 0
                                end
                            end

                            -- Filter out boss if player defense is lower than boss required defense
                            if myDefense <= 0 or myDefense >= bossDefend then
                                local name = mon.showName or (mon.monsterConfigTbl and mon.monsterConfigTbl.name) or
                                    "Unknown"
                                local posX = mon.position and mon.position.x or 0
                                local posY = mon.position and mon.position.y or 0
                                local lid = mon.lid or mon.id

                                local transferId = nil
                                local allMaps = {}
                                if GetAvailableTiers then
                                    for _, tTag in ipairs(GetAvailableTiers()) do
                                        table.insert(allMaps, GetMapsConfigByTier(tTag))
                                    end
                                end
                                for _, mapsConfig in ipairs(allMaps) do
                                    if mapsConfig then
                                        for _, mapCfg in ipairs(mapsConfig) do
                                            if mapCfg.bosses then
                                                for _, bCfgItem in ipairs(mapCfg.bosses) do
                                                    if bCfgItem.id and (bCfgItem.id == cfgId or tonumber(bCfgItem.id) == tonumber(cfgId)) then
                                                        transferId = bCfgItem.transferId
                                                        break
                                                    end
                                                end
                                            end
                                            if transferId then break end
                                        end
                                    end
                                    if transferId then break end
                                end

                                table.insert(hhBosses, {
                                    name = name,
                                    configId = cfgId,
                                    lid = lid,
                                    x = posX,
                                    y = posY,
                                    hhLevel = hhLevel,
                                    hhName = hhName,
                                    bossDefend = bossDefend,
                                    myDefense = myDefense,
                                    transferId = transferId
                                })
                            end
                        end
                    end
                end
            end)

            table.sort(hhBosses, function(a, b)
                return a.hhLevel > b.hhLevel
            end)

            return hhBosses
        end

        -- =========================================================================
        -- [MOD FEATURE]: BÁO CÁO THỐNG KÊ QUA TELEGRAM BOT (TELEGRAM NOTIFICATION)
        -- Mô tả: Gửi dữ liệu thống kê farm boss / map ẩn qua Telegram Webhook Bot API.
        -- =========================================================================
        _G.Mod_SendAnStatsTelegram = function()
            pcall(function()
                if _G.Mod_AnStats_Enabled == false then return end

                local botToken = "8585747708:AAF_633qF-8JzWCDUWsNnqPTrvf9DbXEJa0"
                local chatId = "-5126116516"
                local messageId = 1231

                local todayStr = CS.System.DateTime.Now:ToString("yyyy/MM/dd")
                if _G.Mod_AnStatsDate ~= todayStr then
                    _G.Mod_AnStatsDate = todayStr
                    _G.Mod_AnStats = {}
                    if _G.Mod_SaveAnStats then _G.Mod_SaveAnStats() end
                end

                local nowStr = CS.System.DateTime.Now:ToString("yyyy/MM/dd HH:mm:ss")

                local total = 0
                for k, v in pairs(_G.Mod_AnStats or {}) do
                    total = total + v
                end

                local msgLines = {}
                table.insert(msgLines, string.format("\nTHỐNG KÊ MỞ BẢN ĐỒ ẨN: <b>%d</b>", total))

                for playerName, count in pairs(_G.Mod_AnStats or {}) do
                    table.insert(msgLines, string.format("%s: %d", tostring(playerName), count))
                end

                table.insert(msgLines, string.format("\n<i>Cập nhật lúc: %s</i>", nowStr))

                local fullMsg = table.concat(msgLines, "\n")

                local url = string.format(
                    "https://api.telegram.org/bot%s/editMessageText?chat_id=%s&message_id=%s&text=%s&parse_mode=HTML",
                    botToken,
                    chatId,
                    tostring(messageId),
                    CS.UnityEngine.WWW.EscapeURL(fullMsg)
                )

                CS.UnityEngine.WWW(url)

                -- if _G.WriteLog then
                --     _G.WriteLog("[Telegram AnStats]: " .. fullMsg)
                -- end
            end)
        end

        -- =========================================================================
        -- [MOD FEATURE]: CẤU HÌNH SKILL MAP ẨN (MAP ẨN SKILL MEMORY & AUTO TOGGLE)
        -- Mô tả: Ghi nhớ cấu hình skill tùy chọn cho Map Ẩn, tự động áp dụng khi vào Map Ẩn và rollback khi rời map.
        -- =========================================================================
        _G.Mod_SaveMapAnSkills = function()
            local saved = {}
            local onSkills = {}
            local offSkills = {}
            pcall(function()
                local skills = (_G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.skills) or
                               (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.skills)
                if skills and _G.ClientTable and _G.QiJiHelperData then
                    for _, v in pairs(skills) do
                        local skillData = _G.ClientTable.cfg_Skill_skillManager:TryGetValue(v.sid)
                        if skillData and skillData.groupId and skillData.autoSkillType then
                            local aType = skillData.autoSkillType
                            local isBuff = (aType == (_G.AutoSkillEnum and _G.AutoSkillEnum.BuffSkill or 5))
                            local isGroup = (aType == (_G.AutoSkillEnum and _G.AutoSkillEnum.SelfSelGroupSkill or 9))
                            local isInd = (aType == (_G.AutoSkillEnum and _G.AutoSkillEnum.SelfSelIndSkill or 8))
                            local isCommon = (aType == (_G.AutoSkillEnum and _G.AutoSkillEnum.CommonSkill or 4))

                            if isBuff or isGroup or isInd or isCommon then
                                local isOpen = false
                                if isBuff then
                                    local buffSkill = _G.QiJiHelperData.GetBuffSkill and _G.QiJiHelperData.GetBuffSkill(skillData.groupId)
                                    isOpen = buffSkill and buffSkill.isOpen or false
                                else
                                    local selSkill = _G.QiJiHelperData.GetSelfSelSkill and _G.QiJiHelperData.GetSelfSelSkill(skillData.groupId)
                                    isOpen = selSkill and selSkill.isOpen or false
                                end

                                local sName = skillData.name or tostring(v.sid)
                                local isOnNum = isOpen and 1 or 0
                                local typeFlag = isBuff and "BUFF" or "SKILL"
                                table.insert(saved, tostring(v.sid) .. "=" .. tostring(isOnNum) .. ":" .. typeFlag)
                                if isOpen then
                                    table.insert(onSkills, sName)
                                else
                                    table.insert(offSkills, sName)
                                end
                            end
                        end
                    end
                end
            end)

            if #saved > 0 then
                local dataStr = table.concat(saved, ";")
                pcall(function()
                    CS.UnityEngine.PlayerPrefs.SetString("Mod_MapAn_SavedSkills", dataStr)
                    CS.UnityEngine.PlayerPrefs.Save()
                end)
                local msg = string.format("Đã nhớ %d Skill Map Ẩn (%d Bật, %d Tắt)", #saved, #onSkills, #offSkills)
                if _G.FloatingWordUtility then
                    _G.FloatingWordUtility.QuickMsg(msg)
                end
                if LogMsg then LogMsg(string.format("[MAP ẨN] %s (Bật: %s | Tắt: %s)", msg, table.concat(onSkills, ", "), table.concat(offSkills, ", "))) end
                return true
            else
                if _G.FloatingWordUtility then
                    _G.FloatingWordUtility.QuickMsg("Không tìm thấy dữ liệu Skill để lưu!")
                end
                return false
            end
        end

        _G.Mod_ApplyMapAnSkills = function()
            local dataStr = ""
            pcall(function()
                dataStr = CS.UnityEngine.PlayerPrefs.GetString("Mod_MapAn_SavedSkills", "")
            end)
            if not dataStr or dataStr == "" then
                return
            end

            if not _G.Mod_MapAn_OriginalSkillsSnapshot then
                _G.Mod_MapAn_OriginalSkillsSnapshot = {}
                pcall(function()
                    local skills = (_G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.skills) or
                                   (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.skills)
                    if skills and _G.ClientTable and _G.QiJiHelperData then
                        for _, v in pairs(skills) do
                            local skillData = _G.ClientTable.cfg_Skill_skillManager:TryGetValue(v.sid)
                            if skillData and skillData.groupId and skillData.autoSkillType then
                                local aType = skillData.autoSkillType
                                local isBuff = (aType == (_G.AutoSkillEnum and _G.AutoSkillEnum.BuffSkill or 5))
                                local isGroup = (aType == (_G.AutoSkillEnum and _G.AutoSkillEnum.SelfSelGroupSkill or 9))
                                local isInd = (aType == (_G.AutoSkillEnum and _G.AutoSkillEnum.SelfSelIndSkill or 8))
                                local isCommon = (aType == (_G.AutoSkillEnum and _G.AutoSkillEnum.CommonSkill or 4))

                                if isBuff or isGroup or isInd or isCommon then
                                    local isOpen = false
                                    if isBuff then
                                        local buffSkill = _G.QiJiHelperData.GetBuffSkill and _G.QiJiHelperData.GetBuffSkill(skillData.groupId)
                                        isOpen = buffSkill and buffSkill.isOpen or false
                                    else
                                        local selSkill = _G.QiJiHelperData.GetSelfSelSkill and _G.QiJiHelperData.GetSelfSelSkill(skillData.groupId)
                                        isOpen = selSkill and selSkill.isOpen or false
                                    end
                                    _G.Mod_MapAn_OriginalSkillsSnapshot[v.sid] = {
                                        isOpen = isOpen,
                                        isBuff = isBuff
                                    }
                                end
                            end
                        end
                    end
                end)
            end

            local toggledAny = false
            pcall(function()
                local pairsList = string.split(dataStr, ";")
                for _, pair in ipairs(pairsList) do
                    if pair and pair ~= "" then
                        local parts = string.split(pair, "=")
                        if #parts == 2 then
                            local sId = tonumber(parts[1])
                            local subParts = string.split(parts[2], ":")
                            local isOn = (tonumber(subParts[1]) == 1)
                            local isBuff = (subParts[2] == "BUFF")

                            if subParts[2] == nil and _G.ClientTable then
                                local skillData = _G.ClientTable.cfg_Skill_skillManager:TryGetValue(sId)
                                if skillData and skillData.autoSkillType == (_G.AutoSkillEnum and _G.AutoSkillEnum.BuffSkill or 5) then
                                    isBuff = true
                                end
                            end

                            if sId and _G.QiJiHelperController then
                                if isBuff and _G.QiJiHelperController.SetMeBuffSkill then
                                    _G.QiJiHelperController.SetMeBuffSkill(sId, isOn)
                                    toggledAny = true
                                elseif _G.QiJiHelperController.SetSelfSelSkill then
                                    _G.QiJiHelperController.SetSelfSelSkill(sId, isOn)
                                    toggledAny = true
                                end
                            end
                        end
                    end
                end
            end)

            if toggledAny then
                if _G.QiJiHelperController and _G.QiJiHelperController.Save then _G.QiJiHelperController.Save() end
                if _G.UIManager and _G.UIManager.GetUiByName then
                    local ui = _G.UIManager.GetUiByName("Preference_QiJiHelperUI")
                    if ui and ui.Refresh then ui:Refresh() end
                end
                if LogMsg then LogMsg("[MAP ẨN] Đã chuyển sang cấu hình Skill Map Ẩn đã lưu!") end
            end
        end

        _G.Mod_RestoreMapAnSkills = function()
            if not _G.Mod_MapAn_OriginalSkillsSnapshot then return end

            local toggledAny = false
            pcall(function()
                if _G.QiJiHelperController then
                    for skillId, snapData in pairs(_G.Mod_MapAn_OriginalSkillsSnapshot) do
                        local isOpen = snapData
                        local isBuff = false
                        if type(snapData) == "table" then
                            isOpen = snapData.isOpen
                            isBuff = snapData.isBuff
                        else
                            if _G.ClientTable then
                                local skillData = _G.ClientTable.cfg_Skill_skillManager:TryGetValue(skillId)
                                if skillData and skillData.autoSkillType == (_G.AutoSkillEnum and _G.AutoSkillEnum.BuffSkill or 5) then
                                    isBuff = true
                                end
                            end
                        end

                        if isBuff and _G.QiJiHelperController.SetMeBuffSkill then
                            _G.QiJiHelperController.SetMeBuffSkill(skillId, isOpen)
                            toggledAny = true
                        elseif _G.QiJiHelperController.SetSelfSelSkill then
                            _G.QiJiHelperController.SetSelfSelSkill(skillId, isOpen)
                            toggledAny = true
                        end
                    end
                end
            end)

            _G.Mod_MapAn_OriginalSkillsSnapshot = nil

            if toggledAny then
                if _G.QiJiHelperController and _G.QiJiHelperController.Save then _G.QiJiHelperController.Save() end
                if _G.UIManager and _G.UIManager.GetUiByName then
                    local ui = _G.UIManager.GetUiByName("Preference_QiJiHelperUI")
                    if ui and ui.Refresh then ui:Refresh() end
                end
                if LogMsg then LogMsg("[MAP ẨN] Đã khôi phục cấu hình Skill ban đầu!") end
            end
        end

        -- =========================================================================
        -- [MOD FEATURE]: KHỞI TẠO CANVAS & GIAO DIỆN NỔI MOD CHÍNH (MAIN MOD CANVAS)
        -- =========================================================================
        local GameObject = CS.UnityEngine.GameObject
        local RectTransform = CS.UnityEngine.RectTransform
        local Canvas = CS.UnityEngine.Canvas
        local CanvasScaler = CS.UnityEngine.UI.CanvasScaler
        local GraphicRaycaster = CS.UnityEngine.UI.GraphicRaycaster
        local Vector2 = CS.UnityEngine.Vector2
        local Color = CS.UnityEngine.Color
        local Image = CS.UnityEngine.UI.Image
        local Text = CS.UnityEngine.UI.Text
        local Button = CS.UnityEngine.UI.Button
        local InputField = CS.UnityEngine.UI.InputField
        local Font = CS.UnityEngine.Font
        local Resources = CS.UnityEngine.Resources
        local TextAnchor = CS.UnityEngine.TextAnchor
        local RenderMode = CS.UnityEngine.RenderMode

        local defaultFont = Resources.GetBuiltinResource(typeof(Font), "Arial.ttf")

        local modRoot = GameObject("MySuperModCanvas")
        CS.UnityEngine.Object.DontDestroyOnLoad(modRoot)

        local canvas = modRoot:AddComponent(typeof(Canvas))
        canvas.renderMode = RenderMode.ScreenSpaceOverlay
        canvas.sortingOrder = 9999

        local scaler = modRoot:AddComponent(typeof(CanvasScaler))
        scaler.uiScaleMode = CS.UnityEngine.UI.CanvasScaler.ScaleMode.ScaleWithScreenSize
        scaler.referenceResolution = Vector2(1920, 1080)
        scaler.matchWidthOrHeight = 0.5

        modRoot:AddComponent(typeof(GraphicRaycaster))

        -- =========================================================================
        -- [MOD FEATURE]: BỐ CỤC NÚT NỔI NGOÀI HUD (HUD FLOATING ACTION BUTTONS)
        -- EXEC ở trên (Y=140), VỤT ở dưới (Y=60)
        -- =========================================================================

        -- 1. Floating Execute Script Button (Chỉ hiện cho Admin / Dev)
        if _G.Mod_ExecBtn_Visible == nil then
            pcall(function()
                _G.Mod_ExecBtn_Visible = CS.UnityEngine.PlayerPrefs.GetInt("Mod_ExecBtn_Visible", 0) == 1
            end)
            if _G.Mod_ExecBtn_Visible == nil then _G.Mod_ExecBtn_Visible = false end
        end

        local execBtnGo = GameObject("FloatingExecBtn")
        _G.Mod_FloatingExecBtnGo = execBtnGo
        execBtnGo.transform:SetParent(modRoot.transform, false)
        local execRt = execBtnGo:AddComponent(typeof(RectTransform))
        execRt.anchorMin = Vector2(0, 0)
        execRt.anchorMax = Vector2(0, 0)
        execRt.pivot = Vector2(0, 0)
        execRt.anchoredPosition = Vector2(1, 140)
        execRt.sizeDelta = Vector2(60, 60)

        local execImg = execBtnGo:AddComponent(typeof(Image))
        execImg.color = Color(0.8, 0.2, 0.2, 1)
        execImg.raycastTarget = true

        local execTxtGo = GameObject("ExecTxt")
        execTxtGo.transform:SetParent(execBtnGo.transform, false)
        local execTxtRt = execTxtGo:AddComponent(typeof(RectTransform))
        execTxtRt.anchorMin = Vector2(0, 0)
        execTxtRt.anchorMax = Vector2(1, 1)
        execTxtRt.sizeDelta = Vector2(0, 0)
        local execTxt = execTxtGo:AddComponent(typeof(Text))
        execTxt.text = "EXEC"
        execTxt.color = Color.white
        execTxt.fontSize = 16
        execTxt.alignment = TextAnchor.MiddleCenter
        execTxt.raycastTarget = false
        if defaultFont then execTxt.font = defaultFont end
        execBtnGo:SetActive(_G.Mod_ExecBtn_Visible ~= false)

        local execBtnComp = execBtnGo:AddComponent(typeof(Button))
        execBtnComp.targetGraphic = execImg
        execBtnComp.onClick:AddListener(function()
            if RunExecuteScript then
                RunExecuteScript()
            else
                local path = CS.UnityEngine.Application.persistentDataPath .. "/input.luac"
                if not CS.System.IO.File.Exists(path) then
                    path = "/storage/emulated/0/Android/data/com.vnyh.gp/files/input.luac"
                end
                if CS.System.IO.File.Exists(path) then
                    local bytes = CS.System.IO.File.ReadAllBytes(path)
                    local func, err = load(bytes)
                    if func then
                        local ok, res = pcall(func)
                        if ok then
                            if _G.FloatingWordUtility then
                                _G.FloatingWordUtility.QuickMsg("Thực thi input.luac thành công!")
                            end
                        else
                            if _G.FloatingWordUtility then
                                _G.FloatingWordUtility.QuickMsg("Lỗi script: " .. tostring(res))
                            end
                        end
                    else
                        if _G.FloatingWordUtility then
                            _G.FloatingWordUtility.QuickMsg("Lỗi load bytecode: " .. tostring(err))
                        end
                    end
                else
                    if _G.FloatingWordUtility then _G.FloatingWordUtility.QuickMsg("Chưa tìm thấy file input.luac!") end
                end
            end
        end)

        -- 2. Floating VỤT Button (Mở Mod Menu Panel)
        local btnGo = GameObject("FloatingModBtn")
        btnGo.transform:SetParent(modRoot.transform, false)
        local rt = btnGo:AddComponent(typeof(RectTransform))
        rt.anchorMin = Vector2(0, 0)
        rt.anchorMax = Vector2(0, 0)
        rt.pivot = Vector2(0, 0)
        rt.anchoredPosition = Vector2(1, 60)
        rt.sizeDelta = Vector2(60, 60)

        local img = btnGo:AddComponent(typeof(Image))
        img.color = Color(0.215, 0.490, 0.133, 1.0)
        img.raycastTarget = true

        local txtGo = GameObject("ModText")
        txtGo.transform:SetParent(btnGo.transform, false)
        local txtRt = txtGo:AddComponent(typeof(RectTransform))
        txtRt.anchorMin = Vector2(0, 0)
        txtRt.anchorMax = Vector2(1, 1)
        txtRt.sizeDelta = Vector2(0, 0)
        local txt = txtGo:AddComponent(typeof(Text))
        txt.text = "VỤT"
        txt.color = Color.white
        txt.fontSize = 20
        txt.alignment = TextAnchor.MiddleCenter
        txt.raycastTarget = false
        if defaultFont then txt.font = defaultFont end

        -- 3. Mod Menu Panel ("VỤT" Panel - Cấu hình Server & Bot Controller)
        local panelGo = GameObject("ModMenuPanel")
        panelGo.transform:SetParent(modRoot.transform, false)
        local panelRt = panelGo:AddComponent(typeof(RectTransform))
        panelRt.anchorMin = Vector2(0, 0)
        panelRt.anchorMax = Vector2(0, 0)
        panelRt.pivot = Vector2(0, 0)
        panelRt.anchoredPosition = Vector2(75, 45)
        panelRt.sizeDelta = Vector2(880, 630)  -- [MOD FEATURE] rong hon, thap hon de zoom 1.5x khong tran

        -- Khởi tạo Scale từ PlayerPrefs (mặc định x1.0)
        if _G.Mod_MenuScale == nil then
            pcall(function()
                _G.Mod_MenuScale = CS.UnityEngine.PlayerPrefs.GetFloat("Mod_MenuScale", 1.0)
            end)
            if _G.Mod_MenuScale == nil or _G.Mod_MenuScale <= 0 then
                _G.Mod_MenuScale = 1.0
            end
        end
        panelGo.transform.localScale = CS.UnityEngine.Vector3(_G.Mod_MenuScale, _G.Mod_MenuScale, 1)

        local panelImg = panelGo:AddComponent(typeof(Image))
        panelImg.color = Color(0.08, 0.08, 0.08, 0.96)
        panelImg.raycastTarget = true
        panelGo:SetActive(false)

        local isExpanded = false
        local btnComp = btnGo:AddComponent(typeof(Button))
        btnComp.targetGraphic = img
        btnComp.onClick:AddListener(function()
            isExpanded = not isExpanded
            panelGo:SetActive(isExpanded)
            if isExpanded and _G.ModUpdatePanelBotBtn then
                _G.ModUpdatePanelBotBtn()
            end
        end)

        -- =========================================================================
        -- [MOD FEATURE]: GIAO DIỆN CẤU HÌNH SERVER AUTO FARM (SERVER GRID & CONTROLLER)
        -- =========================================================================

        -- Tiêu đề Panel
        local titleGo = GameObject("ServerPanelTitle")
        titleGo.transform:SetParent(panelGo.transform, false)
        local titleRt = titleGo:AddComponent(typeof(RectTransform))
        titleRt.anchorMin = Vector2(0.5, 1)
        titleRt.anchorMax = Vector2(0.5, 1)
        titleRt.pivot = Vector2(0.5, 1)
        titleRt.anchoredPosition = Vector2(0, -12)
        titleRt.sizeDelta = Vector2(720, 28)
        local titleTxt = titleGo:AddComponent(typeof(Text))
        titleTxt.text = "=== HỆ THỐNG FARM BOT TỰ ĐỘNG - MU VĨNH HẰNG ==="
        titleTxt.color = Color.yellow
        titleTxt.fontSize = 18
        titleTxt.alignment = TextAnchor.MiddleCenter
        titleTxt.raycastTarget = false
        if defaultFont then titleTxt.font = defaultFont end

        -- Helper tạo InputField chuẩn không bị lỗi lớp phủ
        local function CreateSafeInputField(parent, name, posX, posY, width, height, defaultVal, isNumber)
            local inGo = GameObject(name)
            inGo.transform:SetParent(parent.transform, false)
            local inRt = inGo:AddComponent(typeof(RectTransform))
            inRt.anchorMin = Vector2(0, 0.5)
            inRt.anchorMax = Vector2(0, 0.5)
            inRt.pivot = Vector2(0, 0.5)
            inRt.anchoredPosition = Vector2(posX, posY)
            inRt.sizeDelta = Vector2(width, height)

            local inImg = inGo:AddComponent(typeof(Image))
            inImg.color = Color(0.95, 0.95, 0.95, 1)
            inImg.raycastTarget = true

            local txtGo = GameObject("Text")
            txtGo.transform:SetParent(inGo.transform, false)
            local txtRt = txtGo:AddComponent(typeof(RectTransform))
            txtRt.anchorMin = Vector2(0, 0)
            txtRt.anchorMax = Vector2(1, 1)
            txtRt.offsetMin = Vector2(4, 0)
            txtRt.offsetMax = Vector2(-4, 0)

            local txtComp = txtGo:AddComponent(typeof(Text))
            txtComp.text = tostring(defaultVal or "")
            txtComp.color = Color.black
            txtComp.fontSize = 14
            txtComp.alignment = TextAnchor.MiddleCenter
            txtComp.raycastTarget = false
            if defaultFont then txtComp.font = defaultFont end

            local inputComp = inGo:AddComponent(typeof(InputField))
            inputComp.targetGraphic = inImg
            inputComp.textComponent = txtComp
            inputComp.text = tostring(defaultVal or "")
            if isNumber then
                inputComp.contentType = CS.UnityEngine.UI.InputField.ContentType.IntegerNumber
            end

            return inputComp
        end

        -- Helper tạo Text Label chuẩn không chặn raycast
        local function CreateSafeLabel(parent, name, posX, posY, width, height, textVal)
            local lblGo = GameObject(name)
            lblGo.transform:SetParent(parent.transform, false)
            local lRt = lblGo:AddComponent(typeof(RectTransform))
            lRt.anchorMin = Vector2(0, 0.5)
            lRt.anchorMax = Vector2(0, 0.5)
            lRt.pivot = Vector2(0, 0.5)
            lRt.anchoredPosition = Vector2(posX, posY)
            lRt.sizeDelta = Vector2(width, height)

            local txtComp = lblGo:AddComponent(typeof(Text))
            txtComp.text = textVal
            txtComp.color = Color.white
            txtComp.fontSize = 14
            txtComp.alignment = TextAnchor.MiddleLeft
            txtComp.raycastTarget = false
            if defaultFont then txtComp.font = defaultFont end
            return txtComp
        end

        -- ---------------------------------------------------------------------
        -- HÀNG 1: CẤU HÌNH TÀI KHOẢN (Row 1: Y = -42)
        -- ---------------------------------------------------------------------
        local rowAccGo = GameObject("RowAccConfig")
        rowAccGo.transform:SetParent(panelGo.transform, false)
        local rowAccRt = rowAccGo:AddComponent(typeof(RectTransform))
        rowAccRt.anchorMin = Vector2(0, 1)
        rowAccRt.anchorMax = Vector2(1, 1)
        rowAccRt.pivot = Vector2(0.5, 1)
        rowAccRt.anchoredPosition = Vector2(0, -42)
        rowAccRt.sizeDelta = Vector2(-20, 32)

        local savedPrefix = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_AccPrefix", "accvutmuvh")
        local savedAccStart = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_AccStart", 1)
        local savedAccEnd = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_AccEnd", 10)
        local savedPass = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_AccPass", "12345ZXC")
        local savedTargetLvl = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetLevel", 50)

        CreateSafeLabel(rowAccGo, "LblP", 5, 0, 52, 28, "Prefix:")
        local inPrefix = CreateSafeInputField(rowAccGo, "InPrefix", 58, 0, 115, 28, savedPrefix, false)

        CreateSafeLabel(rowAccGo, "LblA", 180, 0, 38, 28, "STT:")
        local inAccStart = CreateSafeInputField(rowAccGo, "InAccStart", 218, 0, 42, 28, savedAccStart, true)
        CreateSafeLabel(rowAccGo, "LblT", 265, 0, 18, 28, "➔")
        local inAccEnd = CreateSafeInputField(rowAccGo, "InAccEnd", 285, 0, 42, 28, savedAccEnd, true)

        CreateSafeLabel(rowAccGo, "LblPw", 335, 0, 42, 28, "Pass:")
        local inAccPass = CreateSafeInputField(rowAccGo, "InAccPass", 378, 0, 92, 28, savedPass, false)

        CreateSafeLabel(rowAccGo, "LblL", 478, 0, 62, 28, "Cày đến:")
        local inTargetLvl = CreateSafeInputField(rowAccGo, "InTargetLvl", 542, 0, 42, 28, savedTargetLvl, true)
        -- [MOD FEATURE]: FARM KC - phơi ô target level ra toàn cục để 2 nút gạt
        -- LV200 / LV50 có thể set giá trị và KHÓA không cho sửa tay.
        _G.Mod_TargetLevelInput = inTargetLvl

        -- Nút Lưu Cấu Hình Acc (Màu cam)
        local btnSaveAccGo = GameObject("BtnSaveAcc")
        btnSaveAccGo.transform:SetParent(rowAccGo.transform, false)
        local bsaRt = btnSaveAccGo:AddComponent(typeof(RectTransform))
        bsaRt.anchorMin = Vector2(0, 0.5)
        bsaRt.anchorMax = Vector2(0, 0.5)
        bsaRt.pivot = Vector2(0, 0.5)
        bsaRt.anchoredPosition = Vector2(595, 0)
        bsaRt.sizeDelta = Vector2(150, 30)

        local bsaImg = btnSaveAccGo:AddComponent(typeof(Image))
        bsaImg.color = Color(0.85, 0.45, 0.1, 1)
        bsaImg.raycastTarget = true

        local bsaTxtGo = GameObject("Text")
        bsaTxtGo.transform:SetParent(btnSaveAccGo.transform, false)
        local bsatRt = bsaTxtGo:AddComponent(typeof(RectTransform))
        bsatRt.anchorMin = Vector2(0, 0)
        bsatRt.anchorMax = Vector2(1, 1)
        local bsaTxt = bsaTxtGo:AddComponent(typeof(Text))
        bsaTxt.text = "LƯU CẤU HÌNH"
        bsaTxt.color = Color.white
        bsaTxt.fontSize = 14
        bsaTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        bsaTxt.alignment = TextAnchor.MiddleCenter
        bsaTxt.raycastTarget = false
        if defaultFont then bsaTxt.font = defaultFont end

        local bsaBtn = btnSaveAccGo:AddComponent(typeof(Button))
        bsaBtn.targetGraphic = bsaImg

        -- ---------------------------------------------------------------------
        -- HÀNG 2: DẢI SERVER & NÚT TIỆN ÍCH (Row 2: Y = -78)
        -- ---------------------------------------------------------------------
        local rowSrvGo = GameObject("RowSrvConfig")
        rowSrvGo.transform:SetParent(panelGo.transform, false)
        local rowSrvRt = rowSrvGo:AddComponent(typeof(RectTransform))
        rowSrvRt.anchorMin = Vector2(0, 1)
        rowSrvRt.anchorMax = Vector2(1, 1)
        rowSrvRt.pivot = Vector2(0.5, 1)
        rowSrvRt.anchoredPosition = Vector2(0, -78)
        rowSrvRt.sizeDelta = Vector2(-20, 32)

        local savedStart = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_ServerStart", 450)
        local savedEnd = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_ServerEnd", 492)
        local savedTargetSrv = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)
        _G.TARGET_SERVER_ID = savedTargetSrv

        CreateSafeLabel(rowSrvGo, "LblRange", 5, 0, 78, 28, "Dải Server:")
        local inputFieldStart = CreateSafeInputField(rowSrvGo, "InputStart", 85, 0, 52, 28, savedStart, true)
        CreateSafeLabel(rowSrvGo, "LblTo", 143, 0, 28, 28, "đến")
        local inputFieldEnd = CreateSafeInputField(rowSrvGo, "InputEnd", 173, 0, 52, 28, savedEnd, true)

        -- Nút CẬP NHẬT GRID (Màu xanh dương)
        local btnUpdateGo = GameObject("BtnUpdate")
        btnUpdateGo.transform:SetParent(rowSrvGo.transform, false)
        local buRt = btnUpdateGo:AddComponent(typeof(RectTransform))
        buRt.anchorMin = Vector2(0, 0.5)
        buRt.anchorMax = Vector2(0, 0.5)
        buRt.pivot = Vector2(0, 0.5)
        buRt.anchoredPosition = Vector2(235, 0)
        buRt.sizeDelta = Vector2(100, 30)
        local buImg = btnUpdateGo:AddComponent(typeof(Image))
        buImg.color = Color(0.2, 0.45, 0.85, 1)
        buImg.raycastTarget = true

        local buTxtGo = GameObject("Text")
        buTxtGo.transform:SetParent(btnUpdateGo.transform, false)
        local butRt = buTxtGo:AddComponent(typeof(RectTransform))
        butRt.anchorMin, butRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        local buTxt = buTxtGo:AddComponent(typeof(Text))
        buTxt.text = "CẬP NHẬT"
        buTxt.color = Color.white
        buTxt.fontSize = 14
        buTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        buTxt.alignment = TextAnchor.MiddleCenter
        buTxt.raycastTarget = false
        if defaultFont then buTxt.font = defaultFont end
        local buBtn = btnUpdateGo:AddComponent(typeof(Button))
        buBtn.targetGraphic = buImg

        -- Nút CHỌN MỚI NHẤT (Màu xanh lá)
        local btnNewestGo = GameObject("BtnNewest")
        btnNewestGo.transform:SetParent(rowSrvGo.transform, false)
        local bnRt = btnNewestGo:AddComponent(typeof(RectTransform))
        bnRt.anchorMin = Vector2(0, 0.5)
        bnRt.anchorMax = Vector2(0, 0.5)
        bnRt.pivot = Vector2(0, 0.5)
        bnRt.anchoredPosition = Vector2(345, 0)
        bnRt.sizeDelta = Vector2(125, 30)
        local bnImg = btnNewestGo:AddComponent(typeof(Image))
        bnImg.color = Color(0.18, 0.62, 0.18, 1)
        bnImg.raycastTarget = true

        local bnTxtGo = GameObject("Text")
        bnTxtGo.transform:SetParent(btnNewestGo.transform, false)
        local bntRt = bnTxtGo:AddComponent(typeof(RectTransform))
        bntRt.anchorMin, bntRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        local bnTxt = bnTxtGo:AddComponent(typeof(Text))
        bnTxt.text = "CHỌN MỚI NHẤT"
        bnTxt.color = Color.white
        bnTxt.fontSize = 13
        bnTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        bnTxt.alignment = TextAnchor.MiddleCenter
        bnTxt.raycastTarget = false
        if defaultFont then bnTxt.font = defaultFont end
        local bnBtn = btnNewestGo:AddComponent(typeof(Button))
        bnBtn.targetGraphic = bnImg

        -- Nút RESET VỀ ACC 1 (Màu tím)
        local btnResetGo = GameObject("BtnResetAcc")
        btnResetGo.transform:SetParent(rowSrvGo.transform, false)
        local brRt = btnResetGo:AddComponent(typeof(RectTransform))
        brRt.anchorMin = Vector2(0, 0.5)
        brRt.anchorMax = Vector2(0, 0.5)
        brRt.pivot = Vector2(0, 0.5)
        brRt.anchoredPosition = Vector2(480, 0)
        brRt.sizeDelta = Vector2(120, 30)
        local brImg = btnResetGo:AddComponent(typeof(Image))
        brImg.color = Color(0.55, 0.25, 0.75, 1)
        brImg.raycastTarget = true

        local brTxtGo = GameObject("Text")
        brTxtGo.transform:SetParent(btnResetGo.transform, false)
        local brtRt = brTxtGo:AddComponent(typeof(RectTransform))
        brtRt.anchorMin, brtRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        local brTxt = brTxtGo:AddComponent(typeof(Text))
        brTxt.text = "RESET VỀ ACC 1"
        brTxt.color = Color.white
        brTxt.fontSize = 13
        brTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        brTxt.alignment = TextAnchor.MiddleCenter
        brTxt.raycastTarget = false
        if defaultFont then brTxt.font = defaultFont end
        local brBtn = btnResetGo:AddComponent(typeof(Button))
        brBtn.targetGraphic = brImg

        -- ---------------------------------------------------------------------
        -- HÀNG 3: DÒNG THỐNG KÊ & TRẠNG THÁI TIẾN ĐỘ REALTIME
        -- ---------------------------------------------------------------------
        local statusGo = GameObject("ServerStatusTxt")
        statusGo.transform:SetParent(panelGo.transform, false)
        local stRt = statusGo:AddComponent(typeof(RectTransform))
        stRt.anchorMin = Vector2(0, 1)
        stRt.anchorMax = Vector2(1, 1)
        stRt.pivot = Vector2(0, 1)
        stRt.anchoredPosition = Vector2(15, -114)
        stRt.sizeDelta = Vector2(-30, 24)
        local statusTxt = statusGo:AddComponent(typeof(Text))
        statusTxt.text = "Đang tải thông tin cấu hình..."
        statusTxt.color = Color(0.2, 0.95, 0.95, 1)
        statusTxt.fontSize = 14
        statusTxt.alignment = TextAnchor.MiddleLeft
        statusTxt.raycastTarget = false
        if defaultFont then statusTxt.font = defaultFont end

        -- Đường kẻ phân cách
        local sepGo = GameObject("SepLine")
        sepGo.transform:SetParent(panelGo.transform, false)
        local sepRt = sepGo:AddComponent(typeof(RectTransform))
        sepRt.anchorMin = Vector2(0, 1)
        sepRt.anchorMax = Vector2(1, 1)
        sepRt.pivot = Vector2(0.5, 1)
        sepRt.anchoredPosition = Vector2(0, -140)
        sepRt.sizeDelta = Vector2(-20, 2)
        local sepImg = sepGo:AddComponent(typeof(Image))
        sepImg.color = Color(0.35, 0.35, 0.35, 0.8)
        sepImg.raycastTarget = false

        -- ---------------------------------------------------------------------
        -- SCROLLVIEW CHỨA LƯỚI SERVER MỤC TIÊU
        -- ---------------------------------------------------------------------
        local scrollGo = GameObject("ServerScrollView")
        scrollGo.transform:SetParent(panelGo.transform, false)
        local sRt = scrollGo:AddComponent(typeof(RectTransform))
        sRt.anchorMin = Vector2(0, 1)
        sRt.anchorMax = Vector2(1, 1)
        sRt.pivot = Vector2(0.5, 1)
        sRt.anchoredPosition = Vector2(0, -146)
        sRt.sizeDelta = Vector2(-20, 122)

        local scrollRect = scrollGo:AddComponent(typeof(CS.UnityEngine.UI.ScrollRect))
        scrollRect.horizontal = false
        scrollRect.vertical = true
        scrollRect.movementType = CS.UnityEngine.UI.ScrollRect.MovementType.Clamped
        scrollRect.scrollSensitivity = 30

        local viewportGo = GameObject("Viewport")
        viewportGo.transform:SetParent(scrollGo.transform, false)
        local vpRt = viewportGo:AddComponent(typeof(RectTransform))
        vpRt.anchorMin = Vector2(0, 0)
        vpRt.anchorMax = Vector2(1, 1)
        vpRt.pivot = Vector2(0, 1)
        vpRt.sizeDelta = Vector2(0, 0)
        viewportGo:AddComponent(typeof(CS.UnityEngine.UI.RectMask2D))

        local contentGo = GameObject("Content")
        contentGo.transform:SetParent(viewportGo.transform, false)
        local contentRt = contentGo:AddComponent(typeof(RectTransform))
        contentRt.anchorMin = Vector2(0, 1)
        contentRt.anchorMax = Vector2(1, 1)
        contentRt.pivot = Vector2(0, 1)
        contentRt.anchoredPosition = Vector2(0, 0)
        contentRt.sizeDelta = Vector2(0, 0)

        scrollRect.viewport = vpRt
        scrollRect.content = contentRt

        local serverTileRefs = {}

        -- =========================================================================
        -- [MOD FEATURE]: ĐỒNG BỘ & KIỂM TRA PHIÊN TÀI KHOẢN / SERVER HIỆN TẠI (ACTIVE SESSION GUARD)
        -- Mô tả: Lưu trữ Email và Server thực tế đang chạy trong phiên (_G.Bot_ActiveSessionEmail,
        --        _G.Bot_ActiveSessionServer). Khi người dùng bấm "LƯU CẤU HÌNH" hoặc đổi Acc/Server
        --        khác với phiên hiện tại, đánh dấu _G.Bot_NeedReloginNewConfig = true để không gán
        --        nhầm Level của nhân vật cũ cho Email mới, và tự động Logout -> Login lại từ đầu khi bấm BẮT ĐẦU.
        -- =========================================================================
        local function EnsureActiveSessionSnapshotBeforeChange()
            pcall(function()
                local inWorld = (_G.Bot_IsInGameWorld == true)
                    or (_G.LoginData and _G.LoginData.InGame == true)
                    or (_G.RoleManager and _G.RoleManager.me ~= nil)
                if inWorld then
                    if not _G.Bot_ActiveSessionEmail or _G.Bot_ActiveSessionEmail == "" then
                        local getAccFn = _G.GetCurrentAccount or GetCurrentAccount
                        local curAcc = getAccFn and getAccFn()
                        local curEmail = curAcc and curAcc.account
                        if curEmail and tostring(curEmail) ~= "" then
                            _G.Bot_ActiveSessionEmail = tostring(curEmail)
                        end
                    end
                    if not _G.Bot_ActiveSessionServer then
                        local curSrv = tonumber(_G.TARGET_SERVER_ID)
                            or (_G.LoginData and _G.LoginData.server and tonumber(_G.LoginData.server[5]))
                            or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)
                        if curSrv then
                            _G.Bot_ActiveSessionServer = tonumber(curSrv)
                        end
                    end
                end
            end)
        end

        local function CheckIfConfigChangedFromActiveSession()
            local targetSrv = tonumber(_G.TARGET_SERVER_ID or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)) or 492
            local getAccFn = _G.GetCurrentAccount or GetCurrentAccount
            local curAcc = getAccFn and getAccFn()
            local curAccEmail = tostring((curAcc and curAcc.account) or "")
            if _G.Bot_ActiveSessionEmail and _G.Bot_ActiveSessionEmail ~= "" and curAccEmail ~= "" then
                if string.lower(curAccEmail) ~= string.lower(tostring(_G.Bot_ActiveSessionEmail)) then
                    return true
                end
            end
            if _G.Bot_ActiveSessionServer and tonumber(_G.Bot_ActiveSessionServer) ~= targetSrv then
                return true
            end
            return false
        end
        _G.CheckIfConfigChangedFromActiveSession = CheckIfConfigChangedFromActiveSession

        local function SyncReloginFlagAfterConfigUpdate()
            if CheckIfConfigChangedFromActiveSession() then
                _G.Bot_NeedReloginNewConfig = true
                if _G.Bot_Running and _G.StopAutoFarmBot then
                    pcall(_G.StopAutoFarmBot)
                end
            else
                _G.Bot_NeedReloginNewConfig = false
            end
        end

        local function UpdateServerStatusUI()
            local targetSrv = _G.TARGET_SERVER_ID or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)
            local getAccFn = _G.GetCurrentAccount or GetCurrentAccount
            local curAcc = getAccFn and getAccFn()
            local curAccEmail = (curAcc and curAcc.account) or "accvutmuvh0001@gmail.com"
            local curAccIdx = _G.CurrentAccountIndex or 1
            local totalAccs = (_G.BotAccounts and #_G.BotAccounts) or 10
            local targetLvl = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetLevel", 50)

            local isPendingNewLogin = (_G.Bot_NeedReloginNewConfig == true) or CheckIfConfigChangedFromActiveSession()
            local pMe = _G.RoleManager and _G.RoleManager.me
            local curLvl = (pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or 1

            if statusTxt and not statusTxt:Equals(nil) then
                if isPendingNewLogin then
                    statusTxt.text = string.format("Mục tiêu: <color=#00ff88>S%d</color> | Acc: <color=#ffff00>%d/%d</color> (%s) | Cày Lv: <color=#ffcc00>Mới/%d</color>",
                        targetSrv, curAccIdx, totalAccs, curAccEmail, targetLvl)
                else
                    statusTxt.text = string.format("Mục tiêu: <color=#00ff88>S%d</color> | Acc: <color=#ffff00>%d/%d</color> (%s) | Cày Lv: <color=#00ff88>%d/%d</color>",
                        targetSrv, curAccIdx, totalAccs, curAccEmail, curLvl, targetLvl)
                end
            end
        end
        _G.Mod_UpdateServerStatusUI = UpdateServerStatusUI

        local function RefreshTileColors()
            local currentTarget = _G.TARGET_SERVER_ID or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)
            for sId, tile in pairs(serverTileRefs) do
                if tile and tile.img and not tile.img:Equals(nil) and tile.txt and not tile.txt:Equals(nil) then
                    if sId == currentTarget then
                        tile.img.color = Color(0.12, 0.72, 0.22, 1.0)
                        tile.txt.color = Color.white
                        tile.txt.text = "★S" .. sId
                        tile.txt.fontStyle = CS.UnityEngine.FontStyle.Normal
                    else
                        tile.img.color = Color(0.22, 0.22, 0.22, 1.0)
                        tile.txt.color = Color(0.75, 0.75, 0.75, 1.0)
                        tile.txt.text = "S" .. sId
                        tile.txt.fontStyle = CS.UnityEngine.FontStyle.Normal
                    end
                end
            end
        end

        local function RenderServerGrid(startId, endId)
            startId = tonumber(startId) or 450
            endId = tonumber(endId) or 492
            if endId < startId then endId = startId end

            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_ServerStart", startId)
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_ServerEnd", endId)
            CS.UnityEngine.PlayerPrefs.Save()

            pcall(function()
                for i = contentGo.transform.childCount - 1, 0, -1 do
                    local child = contentGo.transform:GetChild(i)
                    if child and child.gameObject then
                        CS.UnityEngine.Object.DestroyImmediate(child.gameObject)
                    end
                end
            end)

            serverTileRefs = {}
            local btnW, btnH = 68, 32
            local gapX, gapY = 6, 6
            local startX, startY = 6, -6

            local totalCount = endId - startId + 1
            local totalRows = math.ceil(totalCount / 10)
            local contentHeight = math.max(310, totalRows * (btnH + gapY) + 20)
            contentRt.sizeDelta = Vector2(0, contentHeight)

            local currentTarget = _G.TARGET_SERVER_ID or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)

            for sId = startId, endId do
                local idx = sId - startId
                local col = idx % 10
                local row = math.floor(idx / 10)

                local posX = startX + col * (btnW + gapX)
                local posY = startY - row * (btnH + gapY)

                local tileGo = GameObject("S_" .. sId)
                tileGo.transform:SetParent(contentGo.transform, false)
                local tRt = tileGo:AddComponent(typeof(RectTransform))
                tRt.anchorMin = Vector2(0, 1)
                tRt.anchorMax = Vector2(0, 1)
                tRt.pivot = Vector2(0, 1)
                tRt.anchoredPosition = Vector2(posX, posY)
                tRt.sizeDelta = Vector2(btnW, btnH)

                local tImg = tileGo:AddComponent(typeof(Image))
                tImg.raycastTarget = true

                local isSelected = (sId == currentTarget)
                tImg.color = isSelected and Color(0.12, 0.72, 0.22, 1.0) or Color(0.22, 0.22, 0.22, 1.0)

                local tTxtGo = GameObject("Text")
                tTxtGo.transform:SetParent(tileGo.transform, false)
                local ttRt = tTxtGo:AddComponent(typeof(RectTransform))
                ttRt.anchorMin = Vector2(0, 0)
                ttRt.anchorMax = Vector2(1, 1)
                local tTxt = tTxtGo:AddComponent(typeof(Text))
                tTxt.text = isSelected and ("★S" .. sId) or ("S" .. sId)
                tTxt.color = isSelected and Color.white or Color(0.75, 0.75, 0.75, 1)
                tTxt.fontSize = 13
                tTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
                tTxt.alignment = TextAnchor.MiddleCenter
                tTxt.raycastTarget = false
                if defaultFont then tTxt.font = defaultFont end

                local tBtn = tileGo:AddComponent(typeof(Button))
                tBtn.targetGraphic = tImg
                tBtn.onClick:AddListener(function()
                    EnsureActiveSessionSnapshotBeforeChange()
                    _G.TARGET_SERVER_ID = sId
                    _G.TARGET_SERVER_NAME = "S" .. sId
                    CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_TargetServer", sId)
                    CS.UnityEngine.PlayerPrefs.Save()

                    if _G.BuildBotAccounts then _G.BuildBotAccounts() end
                    SyncReloginFlagAfterConfigUpdate()
                    RefreshTileColors()
                    UpdateServerStatusUI()

                    if _G.FloatingWordUtility then
                        _G.FloatingWordUtility.QuickMsg(string.format("Đã chọn máy chủ mục tiêu: S%d!", sId))
                    end
                end)

                serverTileRefs[sId] = {
                    img = tImg,
                    txt = tTxt
                }
            end

            UpdateServerStatusUI()
        end

        local function SaveAccountSettingsFromUI()
            EnsureActiveSessionSnapshotBeforeChange()
            local pfx = tostring(inPrefix.text or "accvutmuvh"):gsub("%s+", "")
            local aStart = tonumber(inAccStart.text) or 1
            local aEnd = tonumber(inAccEnd.text) or 10
            local aPass = tostring(inAccPass.text or "12345ZXC")
            local tLvl = tonumber(inTargetLvl.text) or 50

            if aEnd < aStart then aEnd = aStart end

            CS.UnityEngine.PlayerPrefs.SetString("Mod_Farm_AccPrefix", pfx)
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_AccStart", aStart)
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_AccEnd", aEnd)
            CS.UnityEngine.PlayerPrefs.SetString("Mod_Farm_AccPass", aPass)
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_TargetLevel", tLvl)

            -- =========================================================================
            -- [MOD FEATURE]: TỰ ĐỘNG RESET TIẾN ĐỘ VỀ ACC 1 KHI LƯU CẤU HÌNH DẢI MỚI
            -- =========================================================================
            _G.CurrentAccountIndex = 1
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_CurAccIndex", 1)
            CS.UnityEngine.PlayerPrefs.Save()

            if _G.BuildBotAccounts then _G.BuildBotAccounts() end
            SyncReloginFlagAfterConfigUpdate()
            UpdateServerStatusUI()

            if _G.FloatingWordUtility then
                if _G.Bot_NeedReloginNewConfig then
                    _G.FloatingWordUtility.QuickMsg(string.format("Đã lưu cấu hình mới: %s [STT %d➔%d] (Lv %d) - Bấm BẮT ĐẦU để chạy Acc/Server mới!", pfx, aStart, aEnd, tLvl))
                else
                    _G.FloatingWordUtility.QuickMsg(string.format("Đã lưu: %s [STT %d➔%d] (Cày Lv %d) - Bắt đầu từ Acc 1!", pfx, aStart, aEnd, tLvl))
                end
            end
        end

        bsaBtn.onClick:AddListener(SaveAccountSettingsFromUI)

        buBtn.onClick:AddListener(function()
            local s = tonumber(inputFieldStart.text) or 450
            local e = tonumber(inputFieldEnd.text) or 492
            RenderServerGrid(s, e)
            if _G.FloatingWordUtility then
                _G.FloatingWordUtility.QuickMsg(string.format("Đã cập nhật hiển thị dải S%d ➔ S%d!", s, e))
            end
        end)

        bnBtn.onClick:AddListener(function()
            EnsureActiveSessionSnapshotBeforeChange()
            local e = tonumber(inputFieldEnd.text) or 492
            _G.TARGET_SERVER_ID = e
            _G.TARGET_SERVER_NAME = "S" .. e
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_TargetServer", e)
            CS.UnityEngine.PlayerPrefs.Save()
            if _G.BuildBotAccounts then _G.BuildBotAccounts() end
            SyncReloginFlagAfterConfigUpdate()
            RefreshTileColors()
            UpdateServerStatusUI()
            if _G.FloatingWordUtility then
                _G.FloatingWordUtility.QuickMsg(string.format("Đã chọn máy chủ mới nhất: S%d!", e))
            end
        end)

        brBtn.onClick:AddListener(function()
            EnsureActiveSessionSnapshotBeforeChange()
            _G.CurrentAccountIndex = 1
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_CurAccIndex", 1)
            CS.UnityEngine.PlayerPrefs.Save()
            SyncReloginFlagAfterConfigUpdate()
            UpdateServerStatusUI()
            if _G.FloatingWordUtility then
                _G.FloatingWordUtility.QuickMsg("Đã reset tiến độ về Tài khoản số 1!")
            end
        end)

        -- Khởi tạo render lần đầu
        RenderServerGrid(savedStart, savedEnd)

        -- =========================================================================
        -- [MOD FEATURE]: BỘ NÚT ĐIỀU HƯỚNG ACC (PREV/NEXT), LOGIN, START/PAUSE, FARM KC & THOÁT PB
        -- Mô tả: Thanh điều khiển 6 nút cân đối dưới đáy panel (Width 780, Height 42):
        --        [◀ PREV] [NEXT ▶] [LOGIN] [▶ BẮT ĐẦU] [Farm KC] [THOÁT PB]
        --        PREV/NEXT chỉ chọn acc chuyển đổi giao diện mục tiêu, KHÔNG đăng xuất.
        --        Nút LOGIN thực hiện đăng xuất & đăng nhập vào tài khoản đang chọn.
        -- =========================================================================

        -- 1. Hàm chuyển đổi chỉ định Account (chỉ chuyển mục tiêu chọn acc, KHÔNG logout)
        local function SelectAccountIndex(delta)
            EnsureActiveSessionSnapshotBeforeChange()
            local totalAccs = (_G.BotAccounts and #_G.BotAccounts) or 1
            local curAccIdx = _G.CurrentAccountIndex or 1
            local targetAccIdx = curAccIdx + delta

            if targetAccIdx < 1 then
                targetAccIdx = 1
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg(string.format("Đang ở Acc đầu tiên [1/%d]!", totalAccs))
                end
            elseif targetAccIdx > totalAccs then
                targetAccIdx = totalAccs
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg(string.format("Đang ở Acc cuối cùng [%d/%d]!", totalAccs, totalAccs))
                end
            else
                _G.CurrentAccountIndex = targetAccIdx
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_CurAccIndex", targetAccIdx)
                CS.UnityEngine.PlayerPrefs.Save()

                local targetAcc = (_G.BotAccounts and _G.BotAccounts[targetAccIdx]) or {}
                local email = targetAcc.account or "Unknown"

                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg(string.format("Đã chọn Acc [%d/%d]: %s", targetAccIdx, totalAccs, email))
                end
            end

            SyncReloginFlagAfterConfigUpdate()
            if _G.Mod_UpdateServerStatusUI then _G.Mod_UpdateServerStatusUI() end
            if UpdateServerStatusUI then UpdateServerStatusUI() end
        end
        _G.SelectAccountIndex = SelectAccountIndex
        _G.SwitchAccountManual = SelectAccountIndex

        -- 2. Hàm thực hiện đăng nhập vào đúng Account đang được chọn
        local function LoginCurrentSelectedAccount()
            local totalAccs = (_G.BotAccounts and #_G.BotAccounts) or 1
            local curAccIdx = _G.CurrentAccountIndex or 1
            local targetAcc = (_G.BotAccounts and _G.BotAccounts[curAccIdx]) or {}
            local email = targetAcc.account or "Unknown"
            local targetSrv = tonumber(_G.TARGET_SERVER_ID or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)) or 492

            _G.Bot_ActiveSessionEmail = tostring(email)
            _G.Bot_ActiveSessionServer = targetSrv
            _G.Bot_NeedReloginNewConfig = false
            if UpdateServerStatusUI then UpdateServerStatusUI() end

            if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                _G.FloatingWordUtility.QuickMsg(string.format("Đang đăng nhập Acc [%d/%d]: %s...", curAccIdx, totalAccs, email))
            end

            -- Gỡ sạch hoàn toàn dữ liệu & trạng thái nhiệm vụ cũ trước khi sang tài khoản mới
            pcall(function()
                local clearFunc = _G.ClearAllTaskDataAndState or ClearAllTaskDataAndState
                if clearFunc then clearFunc() end
            end)

            -- Reset trạng thái tài khoản và chuẩn bị chu trình đăng nhập mới
            _G.CurrentRoleIndex = 1
            _G.TargetRoleIndex = 1
            _G.HasCreatedRoleForTarget = false
            _G.IsRoleCreating = false
            _G.Bot_IsInGameWorld = false
            _G.IsSwitchingAccount = false

            -- ĐĂNG XUẤT RA MÀN HÌNH LOGIN VÀ TỰ ĐỘNG ĐĂNG NHẬP VÀO ACC ĐANG CHỌN
            -- [MOD FEATURE]: FARM KC - log tung buoc de biet bot chet o dau.
            -- Day la ban nut LOGIN GOI THAT (ban trong Main.lua khong duoc dung).
            if _G.FarmKc_Nhat then
                _G.FarmKc_Nhat(string.format(">>> [LOGIN 1/5] Nut LOGIN: acc [%d/%d] %s | server %s",
                    curAccIdx, totalAccs, tostring(email), tostring(targetSrv)))
            end
            local okLogin, errLogin = pcall(function()
                local logoutFunc = _G.ForceLogoutToLogin or ForceLogoutToLogin
                local loginFunc = _G.StartFullLoginProcess or StartFullLoginProcess
                local dismissFunc = _G.DismissBlockers or DismissBlockers
                local tObj = _G.Timer or Timer

                if _G.FarmKc_Nhat then
                    _G.FarmKc_Nhat(string.format("    [LOGIN 2/5] co logout=%s login=%s timer=%s",
                        tostring(logoutFunc ~= nil), tostring(loginFunc ~= nil),
                        tostring(tObj ~= nil and tObj.Start ~= nil)))
                end

                if not logoutFunc then
                    if _G.FarmKc_Nhat then _G.FarmKc_Nhat("!!! [LOGIN] KHONG CO ForceLogoutToLogin - DUNG") end
                    return
                end
                logoutFunc()
                if _G.FarmKc_Nhat then _G.FarmKc_Nhat("    [LOGIN 3/5] Da thoat ve man login, cho 2.5s...") end
                if not (tObj and tObj.Start) then
                    if _G.FarmKc_Nhat then _G.FarmKc_Nhat("!!! [LOGIN] KHONG CO Timer.Start - DUNG") end
                    return
                end
                tObj.Start(2.5, function()
                    if dismissFunc then dismissFunc() end
                    if _G.FarmKc_Nhat then _G.FarmKc_Nhat("    [LOGIN 4/5] Het cho -> goi StartFullLoginProcess") end
                    if not loginFunc then
                        if _G.FarmKc_Nhat then _G.FarmKc_Nhat("!!! [LOGIN] KHONG CO StartFullLoginProcess - DUNG") end
                        return
                    end
                    local okRun, errRun = pcall(loginFunc)
                    if _G.FarmKc_Nhat then
                        _G.FarmKc_Nhat(string.format("    [LOGIN 5/5] StartFullLoginProcess tra ve: ok=%s err=%s",
                            tostring(okRun), tostring(errRun)))
                    end
                end)
            end)
            if not okLogin and _G.FarmKc_Nhat then
                _G.FarmKc_Nhat("!!! [LOGIN] LOI: " .. tostring(errLogin))
            end
        end
        _G.LoginCurrentSelectedAccount = LoginCurrentSelectedAccount


        -- ---------------------------------------------------------------------
        -- =========================================================================
        -- [MOD FEATURE]: HÀNG NÚT PHỤ PHÍA TRÊN BỘ NÚT CHÍNH (Y = 64, HEIGHT = 40)
        -- Mô tả: Chứa nút Toggle BẬT/TẮT Tự động vào Huyết Lâu / Quảng Trường Quỷ (Mặc định: TẮT)
        -- =========================================================================
        _G.Mod_AutoBCDSActive = false

        -- =========================================================================
        -- [MOD FEATURE]: TÁCH 2 NÚT ĐỘC LẬP AUTO HL & AUTO QTQ (Y = 64, HEIGHT = 40)
        -- Mô tả: Cho phép bật/tắt riêng AUTO HL (_G.Mod_AutoBCActive) và AUTO QTQ (_G.Mod_AutoDSActive).
        -- =========================================================================
        if _G.Mod_AutoBCActive == nil then
            local savedBC = 0
            pcall(function() savedBC = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_AutoBC", 0) end)
            _G.Mod_AutoBCActive = (savedBC == 1)
        end
        if _G.Mod_AutoDSActive == nil then
            local savedDS = 0
            pcall(function() savedDS = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_AutoDS", 0) end)
            _G.Mod_AutoDSActive = (savedDS == 1)
        end
        _G.Mod_AutoBCDSActive = (_G.Mod_AutoBCActive or _G.Mod_AutoDSActive)

        local btnBcdsGo = GameObject("BtnToggleAutoBC")
        btnBcdsGo.transform:SetParent(panelGo.transform, false)
        local bcdsRt = btnBcdsGo:AddComponent(typeof(RectTransform))
        bcdsRt.anchorMin = Vector2(0, 0)
        bcdsRt.anchorMax = Vector2(0, 0)
        bcdsRt.pivot = Vector2(0, 0)
        bcdsRt.anchoredPosition = Vector2(15, 64)
        bcdsRt.sizeDelta = Vector2(124, 40)

        local bcdsImg = btnBcdsGo:AddComponent(typeof(Image))
        bcdsImg.color = Color(0.28, 0.28, 0.32, 1)
        bcdsImg.raycastTarget = true

        local bcdsTxtGo = GameObject("Text")
        bcdsTxtGo.transform:SetParent(btnBcdsGo.transform, false)
        local bcdstRt = bcdsTxtGo:AddComponent(typeof(RectTransform))
        bcdstRt.anchorMin, bcdstRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        bcdstRt.sizeDelta = Vector2(0, 0)
        local bcdsTxt = bcdsTxtGo:AddComponent(typeof(Text))
        bcdsTxt.text = _G.Mod_AutoBCActive and "AUTO HL: BẬT" or "AUTO HL: TẮT"
        bcdsTxt.color = Color(0.85, 0.85, 0.85, 1)
        bcdsTxt.fontSize = 13
        bcdsTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        bcdsTxt.alignment = TextAnchor.MiddleCenter
        bcdsTxt.raycastTarget = false
        if defaultFont then bcdsTxt.font = defaultFont end

        _G.UpdateAutoBCBtnUI = function()
            pcall(function()
                if not bcdsTxt or bcdsTxt:Equals(nil) or not bcdsImg or bcdsImg:Equals(nil) then return end
                if _G.Mod_AutoBCActive then
                    bcdsImg.color = Color(0.15, 0.65, 0.30, 1)
                    bcdsTxt.text = "AUTO HL: BẬT"
                    bcdsTxt.color = Color.white
                else
                    bcdsImg.color = Color(0.28, 0.28, 0.32, 1)
                    bcdsTxt.text = "AUTO HL: TẮT"
                    bcdsTxt.color = Color(0.85, 0.85, 0.85, 1)
                end
            end)
        end
        _G.UpdateAutoBCBtnUI()

        local bcdsBtn = btnBcdsGo:AddComponent(typeof(Button))
        bcdsBtn.targetGraphic = bcdsImg
        bcdsBtn.onClick:AddListener(function()
            _G.Mod_AutoBCActive = not _G.Mod_AutoBCActive
            _G.Mod_AutoBCDSActive = (_G.Mod_AutoBCActive or _G.Mod_AutoDSActive)
            pcall(function()
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_AutoBC", _G.Mod_AutoBCActive and 1 or 0)
                CS.UnityEngine.PlayerPrefs.Save()
            end)
            if _G.UpdateAutoBCBtnUI then _G.UpdateAutoBCBtnUI() end
            if _G.Mod_AutoBCActive then
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ BẬT AUTO HUYẾT LÂU (TỰ MUA VÉ 75 KC & XẾP HÀNG SOLO)!")
                end
                if _G.Bot_Running and not _G.Mod_IsRunningInstance and _G.CheckAndRunBloodCastleOrDemonPlaza then
                    _G.CheckAndRunBloodCastleOrDemonPlaza()
                end
            else
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ TẮT AUTO HUYẾT LÂU!")
                end
            end
        end)

        local btnAutoDsGo = GameObject("BtnToggleAutoDS")
        btnAutoDsGo.transform:SetParent(panelGo.transform, false)
        local adsRt = btnAutoDsGo:AddComponent(typeof(RectTransform))
        adsRt.anchorMin, adsRt.anchorMax, adsRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
        adsRt.anchoredPosition = Vector2(145, 64)
        adsRt.sizeDelta = Vector2(130, 40)
        local adsImg = btnAutoDsGo:AddComponent(typeof(Image))
        adsImg.color = Color(0.28, 0.28, 0.32, 1)
        adsImg.raycastTarget = true
        local adsTxtGo = GameObject("Text")
        adsTxtGo.transform:SetParent(btnAutoDsGo.transform, false)
        local adstRt = adsTxtGo:AddComponent(typeof(RectTransform))
        adstRt.anchorMin, adstRt.anchorMax, adstRt.sizeDelta = Vector2(0, 0), Vector2(1, 1), Vector2(0, 0)
        local adsTxt = adsTxtGo:AddComponent(typeof(Text))
        adsTxt.text = _G.Mod_AutoDSActive and "AUTO QTQ: BẬT" or "AUTO QTQ: TẮT"
        adsTxt.color = Color(0.85, 0.85, 0.85, 1)
        adsTxt.fontSize = 13
        adsTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        adsTxt.alignment = TextAnchor.MiddleCenter
        adsTxt.raycastTarget = false
        if defaultFont then adsTxt.font = defaultFont end

        _G.UpdateAutoDSBtnUI = function()
            pcall(function()
                if not adsTxt or adsTxt:Equals(nil) or not adsImg or adsImg:Equals(nil) then return end
                if _G.Mod_AutoDSActive then
                    adsImg.color = Color(0.15, 0.65, 0.30, 1)
                    adsTxt.text = "AUTO QTQ: BẬT"
                    adsTxt.color = Color.white
                else
                    adsImg.color = Color(0.28, 0.28, 0.32, 1)
                    adsTxt.text = "AUTO QTQ: TẮT"
                    adsTxt.color = Color(0.85, 0.85, 0.85, 1)
                end
            end)
        end
        _G.UpdateAutoDSBtnUI()

        _G.UpdateAutoBCDSBtnUI = function()
            if _G.UpdateAutoBCBtnUI then _G.UpdateAutoBCBtnUI() end
            if _G.UpdateAutoDSBtnUI then _G.UpdateAutoDSBtnUI() end
        end

        local adsBtn = btnAutoDsGo:AddComponent(typeof(Button))
        adsBtn.targetGraphic = adsImg
        adsBtn.onClick:AddListener(function()
            _G.Mod_AutoDSActive = not _G.Mod_AutoDSActive
            _G.Mod_AutoBCDSActive = (_G.Mod_AutoBCActive or _G.Mod_AutoDSActive)
            pcall(function()
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_AutoDS", _G.Mod_AutoDSActive and 1 or 0)
                CS.UnityEngine.PlayerPrefs.Save()
            end)
            if _G.UpdateAutoDSBtnUI then _G.UpdateAutoDSBtnUI() end
            if _G.Mod_AutoDSActive then
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ BẬT AUTO QUẢNG TRƯỜNG QUỶ (TỰ MUA VÉ 75 KC)!")
                end
                if _G.Bot_Running and not _G.Mod_IsRunningInstance and _G.CheckAndRunBloodCastleOrDemonPlaza then
                    _G.CheckAndRunBloodCastleOrDemonPlaza()
                end
            else
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ TẮT AUTO QUẢNG TRƯỜNG QUỶ!")
                end
            end
        end)

        if false then _G.UpdateAutoBCDSBtnUI_Old = function()
            pcall(function()
                if not bcdsTxt or bcdsTxt:Equals(nil) or not bcdsImg or bcdsImg:Equals(nil) then return end
                if _G.Mod_AutoBCDSActive then
                    bcdsImg.color = Color(0.15, 0.65, 0.30, 1)
                    bcdsTxt.text = "HL / QTQ: BẬT"
                    bcdsTxt.color = Color.white
                else
                    bcdsImg.color = Color(0.28, 0.28, 0.32, 1)
                    bcdsTxt.text = _G.Mod_AutoBCActive and "AUTO HL: BẬT" or "AUTO HL: TẮT"
                    bcdsTxt.color = Color(0.85, 0.85, 0.85, 1)
                end
            end)
        end

        local bcdsBtn = btnBcdsGo:AddComponent(typeof(Button))
        bcdsBtn.targetGraphic = bcdsImg
        bcdsBtn.onClick:AddListener(function()
            _G.Mod_AutoBCDSActive = not _G.Mod_AutoBCDSActive
            if _G.UpdateAutoBCDSBtnUI then _G.UpdateAutoBCDSBtnUI() end
            if _G.Mod_AutoBCDSActive then
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ BẬT TỰ ĐỘNG VÀO HUYẾT LÂU / QUẢNG TRƯỜNG QUỶ!")
                end
                if _G.Bot_Running and not _G.Mod_IsRunningInstance and _G.CheckAndRunBloodCastleOrDemonPlaza then
                    _G.CheckAndRunBloodCastleOrDemonPlaza()
                end
            else
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ TẮT TỰ ĐỘNG VÀO HUYẾT LÂU / QUẢNG TRƯỜNG QUỶ!")
                end
            end
        end)

        -- ---------------------------------------------------------------------
        -- =========================================================================
        end -- End if false legacy BCDS
        -- [MOD FEATURE]: NÚT TOGGLE BUG QUEST & CẤU HÌNH DELAY NỮ HOÀNG (HÀNG Y = 64)
        -- Mô tả:
        --   1. BUG QUEST: BẬT (Auto chặn & nhận 3108 bằng Mod) / TẮT (Không chặn gì cả, nhận tay thoải mái)
        --   2. [-] Delay Nữ Hoàng: Xs [+] (Default 15s, tăng/giảm 1s, dùng cho Auto Farm KC nghỉ tại Lorencia)
        -- =========================================================================
        if _G.Mod_BugQuestActive == nil then
            local savedBug = 1
            pcall(function() savedBug = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_BugQuest", 1) end)
            _G.Mod_BugQuestActive = true
        end
        if _G.Mod_QueenDelaySec == nil then
            local savedDelay = 20
            pcall(function() savedDelay = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_QueenDelaySec_v2", 20) end)
            _G.Mod_QueenDelaySec = math.max(1, tonumber(savedDelay) or 20)
        end

        local btnBugQGo = GameObject("BtnToggleBugQuest")
        btnBugQGo.transform:SetParent(panelGo.transform, false)
        local bugQRt = btnBugQGo:AddComponent(typeof(RectTransform))
        bugQRt.anchorMin, bugQRt.anchorMax, bugQRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
        bugQRt.anchoredPosition = Vector2(281, 64)
        bugQRt.sizeDelta = Vector2(132, 40)

        local bugQImg = btnBugQGo:AddComponent(typeof(Image))
        bugQImg.raycastTarget = true

        local bugQTxtGo = GameObject("Text")
        bugQTxtGo.transform:SetParent(btnBugQGo.transform, false)
        local bugQtRt = bugQTxtGo:AddComponent(typeof(RectTransform))
        bugQtRt.anchorMin, bugQtRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        bugQtRt.sizeDelta = Vector2(0, 0)
        local bugQTxt = bugQTxtGo:AddComponent(typeof(Text))
        bugQTxt.fontSize = 13
        bugQTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        bugQTxt.alignment = TextAnchor.MiddleCenter
        bugQTxt.raycastTarget = false
        if defaultFont then bugQTxt.font = defaultFont end

        _G.UpdateBugQuestBtnUI = function()
            pcall(function()
                if not bugQTxt or bugQTxt:Equals(nil) or not bugQImg or bugQImg:Equals(nil) then return end
                if _G.Mod_BugQuestActive then
                    bugQImg.color = Color(0.15, 0.65, 0.30, 1)
                    bugQTxt.text = "BUG QUEST: BẬT"
                    bugQTxt.color = Color.white
                else
                    bugQImg.color = Color(0.28, 0.28, 0.32, 1)
                    bugQTxt.text = "BUG QUEST: TẮT"
                    bugQTxt.color = Color(0.85, 0.85, 0.85, 1)
                end
            end)
        end
        _G.UpdateBugQuestBtnUI()

        local bugQBtn = btnBugQGo:AddComponent(typeof(Button))
        bugQBtn.targetGraphic = bugQImg
        bugQBtn.onClick:AddListener(function()
            _G.Mod_BugQuestActive = not _G.Mod_BugQuestActive
            pcall(function()
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_BugQuest", _G.Mod_BugQuestActive and 1 or 0)
                CS.UnityEngine.PlayerPrefs.Save()
            end)
            if _G.UpdateBugQuestBtnUI then _G.UpdateBugQuestBtnUI() end
            if _G.Mod_BugQuestActive then
                _G.Bot_QueenBugUnavailable = false
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ BẬT BUG QUEST (TỰ ĐỘNG CHẶN & NHẬN BẰNG MOD)!")
                end
            else
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ TẮT BUG QUEST (KHÔNG CHẶN NHẬN NHIỆM VỤ)!")
                end
            end
        end)

        -- =========================================================================
        -- [MOD FEATURE]: BỘ NÚT BẬT/TẮT MUA GÓI KIM CƯƠNG KHÓA (MỞ SV & PHÚC LỢI NGÀY)
        -- Mô tả: 5 nút toggle ở cột trái (dưới danh sách server), mặc định BẬT, lưu PlayerPrefs
        --        "Mod_Farm_Pack_<key>". Gói nào TẮT thì bot bỏ qua (không mua, không giữ KC chờ).
        --        - Sự Kiện Mở SV: Quà Thuốc 120 KC | Quà Cường Hóa 180 KC (gộp 2 gói 180) | Quà Cường Hóa 300 KC
        --        - Phúc Lợi Ngày: Quà KC I 180 KC | Quà KC II 480 KC
        -- =========================================================================
        _G.Mod_PackToggleState = _G.Mod_PackToggleState or {}
        local PACK_TOGGLE_UI = {
            { key = "OpenExp120", label = "Thuốc 120KC",   x = 15,  y = 254 },
            { key = "OpenEnh180", label = "CH 180KC",      x = 145, y = 254 },
            { key = "OpenEnh300", label = "CH 300KC",      x = 275, y = 254 },
            { key = "DailyKC1",   label = "KC I 180KC",    x = 15,  y = 186 },
            { key = "DailyKC2",   label = "KC II 480KC",   x = 145, y = 186 },
        }
        local function GetPackToggleUIState(key)
            local v = _G.Mod_PackToggleState[key]
            if v == nil then
                local saved = 1
                pcall(function() saved = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_Pack_" .. key, 1) end)
                v = (tonumber(saved) or 1) ~= 0
                _G.Mod_PackToggleState[key] = v
            end
            return v
        end
        local function CreatePackHeader(hName, hText, posY)
            local hGo = GameObject(hName)
            hGo.transform:SetParent(panelGo.transform, false)
            local hRt = hGo:AddComponent(typeof(RectTransform))
            hRt.anchorMin, hRt.anchorMax, hRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
            hRt.anchoredPosition = Vector2(15, posY)
            hRt.sizeDelta = Vector2(390, 24)
            local hTxt = hGo:AddComponent(typeof(Text))
            hTxt.text = hText
            hTxt.fontSize = 13
            hTxt.fontStyle = CS.UnityEngine.FontStyle.Bold
            hTxt.alignment = TextAnchor.MiddleLeft
            hTxt.color = Color(1, 0.85, 0.35, 1)
            hTxt.raycastTarget = false
            if defaultFont then hTxt.font = defaultFont end
        end
        CreatePackHeader("LblPackOpenServer", "SỰ KIỆN MỞ SV (MUA KHI BẬT):", 290)
        -- =========================================================================
        -- [MOD FEATURE]: FARM KC - Ô USERNAME WEB + 2 NÚT GẠT CHẾ ĐỘ MÃ MỜI
        -- Mô tả: Hàng điều khiển riêng cho tính năng FARM KC (mã mời Rồng Vàng).
        --        - LV200 & FARM MÃ MỜI : khóa target level = 200 (acc đi mời)
        --        - LV50 & NHẬP MÃ MỜI  : khóa target level = 50  (acc được mời)
        --        Hai nút LOẠI TRỪ NHAU. Tắt cả hai -> trả quyền sửa target level.
        --        Lưu PlayerPrefs "Mod_Farm_InviteMode" = NONE | LV200 | LV50
        --        Ô USER WEB -> PlayerPrefs "Mod_Farm_WebUsername" (gửi kèm mọi API)
        -- =========================================================================
        pcall(function()
            -- Vung trong ben PHAI panel (danh sach server chiem het ben trai)
            local FKC_X     = 466   -- cot bat dau
            local FKC_ROW_Y = 254   -- hang 2 nut gat
            local FKC_ROW2_Y = 212  -- hang o USER WEB

            -- Tiêu đề hàng
            pcall(function()
                local hGo = GameObject("LblFarmKcHeader")
                hGo.transform:SetParent(panelGo.transform, false)
                local hRt = hGo:AddComponent(typeof(RectTransform))
                hRt.anchorMin, hRt.anchorMax, hRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
                hRt.anchoredPosition = Vector2(FKC_X, 290)
                hRt.sizeDelta = Vector2(310, 24)
                local hTxt = hGo:AddComponent(typeof(Text))
                hTxt.text = "FARM KC - MÃ MỜI RỒNG VÀNG:"
                hTxt.fontSize = 13
                hTxt.fontStyle = CS.UnityEngine.FontStyle.Bold
                hTxt.alignment = TextAnchor.MiddleLeft
                hTxt.color = Color(1, 0.85, 0.35, 1)
                hTxt.raycastTarget = false
                if defaultFont then hTxt.font = defaultFont end
            end)

            -- Đọc chế độ đang lưu
            if _G.Mod_Farm_InviteMode == nil then
                local saved = "NONE"
                pcall(function()
                    saved = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_InviteMode", "NONE")
                end)
                if saved ~= "LV200" and saved ~= "LV50" then saved = "NONE" end
                _G.Mod_Farm_InviteMode = saved
            end

            -- Hàm dùng chung: áp dụng chế độ -> set target level + lưu
            _G.Mod_FarmKc_ApplyInviteMode = function(mode, silent)
                if mode ~= "LV200" and mode ~= "LV50" then mode = "NONE" end
                _G.Mod_Farm_InviteMode = mode
                pcall(function()
                    CS.UnityEngine.PlayerPrefs.SetString("Mod_Farm_InviteMode", mode)
                    if mode == "LV200" then
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_TargetLevel", 200)
                    elseif mode == "LV50" then
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_TargetLevel", 50)
                    end
                    CS.UnityEngine.PlayerPrefs.Save()
                end)
                -- Đồng bộ ô nhập target level trên UI (nếu đang mở) + khóa/mở
                pcall(function()
                    if _G.Mod_TargetLevelInput and not _G.Mod_TargetLevelInput:Equals(nil) then
                        if mode == "LV200" then
                            _G.Mod_TargetLevelInput.text = "200"
                            _G.Mod_TargetLevelInput.interactable = false
                        elseif mode == "LV50" then
                            _G.Mod_TargetLevelInput.text = "50"
                            _G.Mod_TargetLevelInput.interactable = false
                        else
                            _G.Mod_TargetLevelInput.interactable = true
                        end
                    end
                end)
                if _G.UpdateFarmKcModeBtnUI then pcall(_G.UpdateFarmKcModeBtnUI) end
                if not silent and _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    if mode == "LV200" then
                        _G.FloatingWordUtility.QuickMsg("CHẾ ĐỘ: LV200 & FARM MÃ MỜI (target level khóa = 200)")
                    elseif mode == "LV50" then
                        _G.FloatingWordUtility.QuickMsg("CHẾ ĐỘ: LV50 & NHẬP MÃ MỜI (target level khóa = 50)")
                    else
                        _G.FloatingWordUtility.QuickMsg("ĐÃ TẮT CHẾ ĐỘ MÃ MỜI (tự chỉnh target level như cũ)")
                    end
                end
            end

            -- ---------- Hàm dựng 1 nút gạt ----------
            local modeButtons = {}
            local function CreateModeToggle(name, posX, label, modeKey)
                local go = GameObject(name)
                go.transform:SetParent(panelGo.transform, false)
                local rt = go:AddComponent(typeof(RectTransform))
                rt.anchorMin, rt.anchorMax, rt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
                rt.anchoredPosition = Vector2(posX, FKC_ROW_Y)
                rt.sizeDelta = Vector2(150, 34)

                local img = go:AddComponent(typeof(Image))
                img.raycastTarget = true

                local tGo = GameObject("Text")
                tGo.transform:SetParent(go.transform, false)
                local tRt = tGo:AddComponent(typeof(RectTransform))
                tRt.anchorMin, tRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
                tRt.sizeDelta = Vector2(0, 0)
                local txt = tGo:AddComponent(typeof(Text))
                txt.fontSize = 12
                txt.alignment = TextAnchor.MiddleCenter
                txt.raycastTarget = false
                if defaultFont then txt.font = defaultFont end

                table.insert(modeButtons, { img = img, txt = txt, mode = modeKey, label = label })

                local btn = go:AddComponent(typeof(Button))
                btn.targetGraphic = img
                btn.onClick:AddListener(function()
                    -- bấm lại chính nó = tắt; bấm nút kia = chuyển (loại trừ nhau)
                    if _G.Mod_Farm_InviteMode == modeKey then
                        _G.Mod_FarmKc_ApplyInviteMode("NONE")
                    else
                        _G.Mod_FarmKc_ApplyInviteMode(modeKey)
                    end
                end)
            end

            _G.UpdateFarmKcModeBtnUI = function()
                pcall(function()
                    for _, b in ipairs(modeButtons) do
                        if b.img and not b.img:Equals(nil) and b.txt and not b.txt:Equals(nil) then
                            if _G.Mod_Farm_InviteMode == b.mode then
                                b.img.color = Color(0.15, 0.65, 0.30, 1)
                                b.txt.text = b.label .. ": BẬT"
                                b.txt.color = Color.white
                            else
                                b.img.color = Color(0.28, 0.28, 0.32, 1)
                                b.txt.text = b.label .. ": TẮT"
                                b.txt.color = Color(0.85, 0.85, 0.85, 1)
                            end
                        end
                    end
                end)
            end

            CreateModeToggle("BtnFarmKcLv200", FKC_X,       "LV200 FARM MÃ", "LV200")
            CreateModeToggle("BtnFarmKcLv50",  FKC_X + 158, "LV50 NHẬP MÃ",  "LV50")
            _G.UpdateFarmKcModeBtnUI()

            -- ---------- Ô nhập USERNAME WEB ----------
            CreateSafeLabel(panelGo, "LblFarmKcUser", FKC_X, 0, 76, 24, "USER WEB:")
            local savedUser = ""
            pcall(function()
                savedUser = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_WebUsername", "")
            end)
            local userInput = CreateSafeInputField(panelGo, "InFarmKcUser", FKC_X + 78, 0, 150, 34, savedUser, false)
            _G.Mod_FarmKc_WebUserInput = userInput
            pcall(function()
                local uRt = userInput.gameObject:GetComponent(typeof(RectTransform))
                uRt.anchorMin, uRt.anchorMax, uRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
                uRt.anchoredPosition = Vector2(FKC_X + 78, FKC_ROW2_Y)
                local lblRt = panelGo.transform:Find("LblFarmKcUser"):GetComponent(typeof(RectTransform))
                lblRt.anchorMin, lblRt.anchorMax, lblRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
                lblRt.anchoredPosition = Vector2(FKC_X, FKC_ROW2_Y + 5)
            end)

            -- Lấy username web (ưu tiên ô đang nhập, sau đó PlayerPrefs)
            _G.Mod_FarmKc_GetWebUsername = function()
                local u = ""
                pcall(function()
                    if _G.Mod_FarmKc_WebUserInput and not _G.Mod_FarmKc_WebUserInput:Equals(nil) then
                        u = tostring(_G.Mod_FarmKc_WebUserInput.text or "")
                    end
                end)
                if u == "" then
                    pcall(function()
                        u = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_WebUsername", "")
                    end)
                end
                return (string.gsub(tostring(u or ""), "^%s*(.-)%s*$", "%1"))
            end

            -- ---------- Nút LƯU username web ----------
            local saveGo = GameObject("BtnFarmKcSaveUser")
            saveGo.transform:SetParent(panelGo.transform, false)
            local saveRt = saveGo:AddComponent(typeof(RectTransform))
            saveRt.anchorMin, saveRt.anchorMax, saveRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
            saveRt.anchoredPosition = Vector2(FKC_X + 234, FKC_ROW2_Y)
            saveRt.sizeDelta = Vector2(74, 34)
            local saveImg = saveGo:AddComponent(typeof(Image))
            saveImg.color = Color(0.20, 0.45, 0.75, 1)
            saveImg.raycastTarget = true
            local sTxtGo = GameObject("Text")
            sTxtGo.transform:SetParent(saveGo.transform, false)
            local sTxtRt = sTxtGo:AddComponent(typeof(RectTransform))
            sTxtRt.anchorMin, sTxtRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
            sTxtRt.sizeDelta = Vector2(0, 0)
            local sTxt = sTxtGo:AddComponent(typeof(Text))
            sTxt.text = "LƯU"
            sTxt.fontSize = 13
            sTxt.color = Color.white
            sTxt.alignment = TextAnchor.MiddleCenter
            sTxt.raycastTarget = false
            if defaultFont then sTxt.font = defaultFont end
            local saveBtn = saveGo:AddComponent(typeof(Button))
            saveBtn.targetGraphic = saveImg
            saveBtn.onClick:AddListener(function()
                local u = ""
                pcall(function() u = tostring(userInput.text or "") end)
                u = (string.gsub(u, "^%s*(.-)%s*$", "%1"))
                pcall(function()
                    CS.UnityEngine.PlayerPrefs.SetString("Mod_Farm_WebUsername", u)
                    CS.UnityEngine.PlayerPrefs.Save()
                end)
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    if u == "" then
                        _G.FloatingWordUtility.QuickMsg("CHƯA NHẬP USERNAME WEB!")
                    else
                        _G.FloatingWordUtility.QuickMsg("ĐÃ LƯU USERNAME WEB: " .. u)
                    end
                end
            end)

            -- ---------- Nút gạt DEBUG KẾT QUẢ FARM ----------
            -- Mô tả: TẮT thì bỏ qua toàn bộ việc ghi file kết quả / thời gian farm
            --        (account_level_details.json, farm_success/failed_accounts.txt)
            --        và ẩn nút nổi [KQ] -> giảm đọc ghi file, đỡ lag khi chạy nhiều acc.
            if _G.Mod_Farm_DebugResult == nil then
                local saved = 1
                pcall(function()
                    saved = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_DebugResult", 1)
                end)
                _G.Mod_Farm_DebugResult = (tonumber(saved) or 1) ~= 0
            end

            local dbgGo = GameObject("BtnFarmKcDebug")
            dbgGo.transform:SetParent(panelGo.transform, false)
            local dbgRt = dbgGo:AddComponent(typeof(RectTransform))
            dbgRt.anchorMin, dbgRt.anchorMax, dbgRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
            dbgRt.anchoredPosition = Vector2(FKC_X, FKC_ROW2_Y - 40)
            dbgRt.sizeDelta = Vector2(308, 32)
            local dbgImg = dbgGo:AddComponent(typeof(Image))
            dbgImg.raycastTarget = true
            local dbgTxtGo = GameObject("Text")
            dbgTxtGo.transform:SetParent(dbgGo.transform, false)
            local dbgTxtRt = dbgTxtGo:AddComponent(typeof(RectTransform))
            dbgTxtRt.anchorMin, dbgTxtRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
            dbgTxtRt.sizeDelta = Vector2(0, 0)
            local dbgTxt = dbgTxtGo:AddComponent(typeof(Text))
            dbgTxt.fontSize = 12
            dbgTxt.alignment = TextAnchor.MiddleCenter
            dbgTxt.raycastTarget = false
            if defaultFont then dbgTxt.font = defaultFont end

            _G.UpdateFarmKcDebugBtnUI = function()
                pcall(function()
                    if not dbgTxt or dbgTxt:Equals(nil) or not dbgImg or dbgImg:Equals(nil) then return end
                    if _G.Mod_Farm_DebugResult then
                        dbgImg.color = Color(0.15, 0.65, 0.30, 1)
                        dbgTxt.text = "DEBUG KẾT QUẢ FARM: BẬT"
                        dbgTxt.color = Color.white
                    else
                        dbgImg.color = Color(0.28, 0.28, 0.32, 1)
                        dbgTxt.text = "DEBUG KẾT QUẢ FARM: TẮT"
                        dbgTxt.color = Color(0.85, 0.85, 0.85, 1)
                    end
                end)
            end
            _G.UpdateFarmKcDebugBtnUI()

            local dbgBtn = dbgGo:AddComponent(typeof(Button))
            dbgBtn.targetGraphic = dbgImg
            dbgBtn.onClick:AddListener(function()
                _G.Mod_Farm_DebugResult = not _G.Mod_Farm_DebugResult
                pcall(function()
                    CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_DebugResult", _G.Mod_Farm_DebugResult and 1 or 0)
                    CS.UnityEngine.PlayerPrefs.Save()
                end)
                if _G.UpdateFarmKcDebugBtnUI then _G.UpdateFarmKcDebugBtnUI() end
                -- Ẩn/hiện nút nổi [KQ] theo trạng thái
                pcall(function()
                    if _G.Mod_KqBtnGo and not _G.Mod_KqBtnGo:Equals(nil) then
                        _G.Mod_KqBtnGo:SetActive(_G.Mod_Farm_DebugResult)
                    end
                end)
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    if _G.Mod_Farm_DebugResult then
                        _G.FloatingWordUtility.QuickMsg("ĐÃ BẬT GHI NHẬN KẾT QUẢ FARM")
                    else
                        _G.FloatingWordUtility.QuickMsg("ĐÃ TẮT GHI NHẬN KẾT QUẢ FARM (giảm lag)")
                    end
                end
            end)

            -- Áp dụng lại chế độ đã lưu khi mở menu (im lặng, không hiện thông báo)
            _G.Mod_FarmKc_ApplyInviteMode(_G.Mod_Farm_InviteMode, true)
        end)




        CreatePackHeader("LblPackDaily", "PHÚC LỢI NGÀY (MUA KHI BẬT):", 222)

        local packToggleRefreshers = {}
        for _, def in ipairs(PACK_TOGGLE_UI) do
            local pGo = GameObject("BtnPack_" .. def.key)
            pGo.transform:SetParent(panelGo.transform, false)
            local pRt = pGo:AddComponent(typeof(RectTransform))
            pRt.anchorMin, pRt.anchorMax, pRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
            pRt.anchoredPosition = Vector2(def.x, def.y)
            pRt.sizeDelta = Vector2(126, 34)
            local pImg = pGo:AddComponent(typeof(Image))
            pImg.raycastTarget = true

            local pTxtGo = GameObject("Text")
            pTxtGo.transform:SetParent(pGo.transform, false)
            local pTxtRt = pTxtGo:AddComponent(typeof(RectTransform))
            pTxtRt.anchorMin, pTxtRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
            pTxtRt.sizeDelta = Vector2(0, 0)
            local pTxt = pTxtGo:AddComponent(typeof(Text))
            pTxt.fontSize = 13
            pTxt.alignment = TextAnchor.MiddleCenter
            pTxt.raycastTarget = false
            if defaultFont then pTxt.font = defaultFont end

            local function Refresh()
                pcall(function()
                    if not pTxt or pTxt:Equals(nil) or not pImg or pImg:Equals(nil) then return end
                    if GetPackToggleUIState(def.key) then
                        pImg.color = Color(0.15, 0.65, 0.30, 1)
                        pTxt.text = def.label .. ": BẬT"
                        pTxt.color = Color.white
                    else
                        pImg.color = Color(0.28, 0.28, 0.32, 1)
                        pTxt.text = def.label .. ": TẮT"
                        pTxt.color = Color(0.85, 0.85, 0.85, 1)
                    end
                end)
            end
            packToggleRefreshers[#packToggleRefreshers + 1] = Refresh
            Refresh()

            local pBtn = pGo:AddComponent(typeof(Button))
            pBtn.targetGraphic = pImg
            pBtn.onClick:AddListener(function()
                local newVal = not GetPackToggleUIState(def.key)
                _G.Mod_PackToggleState[def.key] = newVal
                pcall(function()
                    CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_Pack_" .. def.key, newVal and 1 or 0)
                    CS.UnityEngine.PlayerPrefs.Save()
                end)
                Refresh()
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg((newVal and "ĐÃ BẬT MUA " or "ĐÃ TẮT MUA ") .. def.label)
                end
            end)
        end
        _G.UpdatePackToggleBtnUI = function()
            for _, fn in ipairs(packToggleRefreshers) do fn() end
        end

        local function CreateDelayStepBtn(btnName, label, posX, onClickFn, posY)
            local bGo = GameObject(btnName)
            bGo.transform:SetParent(panelGo.transform, false)
            local bRt = bGo:AddComponent(typeof(RectTransform))
            bRt.anchorMin, bRt.anchorMax, bRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
            bRt.anchoredPosition = Vector2(posX, posY or 64)
            bRt.sizeDelta = Vector2(42, 40)
            local bImg = bGo:AddComponent(typeof(Image))
            bImg.color = Color(0.25, 0.25, 0.28, 1)
            bImg.raycastTarget = true
            local tGo = GameObject("Text")
            tGo.transform:SetParent(bGo.transform, false)
            local tRt = tGo:AddComponent(typeof(RectTransform))
            tRt.anchorMin, tRt.anchorMax, tRt.sizeDelta = Vector2(0, 0), Vector2(1, 1), Vector2(0, 0)
            local tComp = tGo:AddComponent(typeof(Text))
            tComp.text = label
            tComp.color = Color.white
            tComp.fontSize = 20
            tComp.fontStyle = CS.UnityEngine.FontStyle.Bold
            tComp.alignment = TextAnchor.MiddleCenter
            tComp.raycastTarget = false
            if defaultFont then tComp.font = defaultFont end
            local btn = bGo:AddComponent(typeof(Button))
            btn.targetGraphic = bImg
            btn.onClick:AddListener(onClickFn)
        end

        -- =========================================================================
        -- [MOD FEATURE]: CẤU HÌNH % VƯỢT THỦ TỪ LV 145+ (NGAY TRÊN DELAY NỮ HOÀNG)
        -- Mô tả: Mặc định 10%, tăng/giảm 1 đơn vị mỗi lần bấm, lưu vào PlayerPrefs ("Mod_Farm_OverDefPct").
        -- =========================================================================
        if _G.Mod_OverDefPct == nil then
            pcall(function()
                _G.Mod_OverDefPct = tonumber(CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_OverDefPct", 10))
            end)
            if _G.Mod_OverDefPct == nil then _G.Mod_OverDefPct = 10 end
        end

        -- =========================================================================
        -- [MOD FEATURE]: CẤU HÌNH LV BỎ NH (NGAY TRÊN % VƯỢT THỦ, Y = 160)
        -- Mô tả: Mặc định Lv 145, tăng/giảm 1 đơn vị mỗi lần bấm, lưu vào PlayerPrefs ("Mod_Farm_StopQueenLevel").
        --        Khi nhân vật đạt >= Lv Bỏ NH: Ngắt chu trình Farm Nữ Hoàng và mở khóa điều kiện vào AUTO HL / AUTO QTQ.
        -- =========================================================================
        if _G.Mod_StopQueenLevel == nil then
            pcall(function()
                _G.Mod_StopQueenLevel = tonumber(CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_StopQueenLevel", 145))
            end)
            if not _G.Mod_StopQueenLevel or _G.Mod_StopQueenLevel < 1 then
                _G.Mod_StopQueenLevel = 145
            end
        end

        local stopQueenLblGo = GameObject("StopQueenLvlLabel")
        stopQueenLblGo.transform:SetParent(panelGo.transform, false)
        local stopQueenRt = stopQueenLblGo:AddComponent(typeof(RectTransform))
        stopQueenRt.anchorMin, stopQueenRt.anchorMax, stopQueenRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
        stopQueenRt.anchoredPosition = Vector2(466, 160)
        stopQueenRt.sizeDelta = Vector2(253, 40)
        local stopQueenTxt = stopQueenLblGo:AddComponent(typeof(Text))
        stopQueenTxt.text = "Lv Bỏ NH: " .. tostring(_G.Mod_StopQueenLevel)
        stopQueenTxt.color = Color(0.55, 0.92, 1.0, 1)
        stopQueenTxt.fontSize = 15
        stopQueenTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        stopQueenTxt.alignment = TextAnchor.MiddleCenter
        stopQueenTxt.raycastTarget = false
        if defaultFont then stopQueenTxt.font = defaultFont end

        local function SaveAndRefreshStopQueenLvl(newVal)
            _G.Mod_StopQueenLevel = math.max(1, math.min(400, tonumber(newVal) or 145))
            pcall(function()
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_StopQueenLevel", _G.Mod_StopQueenLevel)
                CS.UnityEngine.PlayerPrefs.Save()
            end)
            if stopQueenTxt and not stopQueenTxt:Equals(nil) then
                stopQueenTxt.text = "Lv Bỏ NH: " .. tostring(_G.Mod_StopQueenLevel)
            end
        end

        CreateDelayStepBtn("BtnStopQueenLvlMinus", "-", 420, function()
            SaveAndRefreshStopQueenLvl((tonumber(_G.Mod_StopQueenLevel) or 145) - 1)
        end, 160)
        CreateDelayStepBtn("BtnStopQueenLvlPlus", "+", 723, function()
            SaveAndRefreshStopQueenLvl((tonumber(_G.Mod_StopQueenLevel) or 145) + 1)
        end, 160)

        local overDefLblGo = GameObject("OverDefLabel")
        overDefLblGo.transform:SetParent(panelGo.transform, false)
        local overDefRt = overDefLblGo:AddComponent(typeof(RectTransform))
        overDefRt.anchorMin, overDefRt.anchorMax, overDefRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
        overDefRt.anchoredPosition = Vector2(466, 112)
        overDefRt.sizeDelta = Vector2(253, 40)
        local overDefTxt = overDefLblGo:AddComponent(typeof(Text))
        overDefTxt.text = "% Vượt Thủ: " .. tostring(_G.Mod_OverDefPct) .. "%"
        overDefTxt.color = Color(1, 0.9, 0.55, 1)
        overDefTxt.fontSize = 15
        overDefTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        overDefTxt.alignment = TextAnchor.MiddleCenter
        overDefTxt.raycastTarget = false
        if defaultFont then overDefTxt.font = defaultFont end

        local function SaveAndRefreshOverDefPct(newVal)
            _G.Mod_OverDefPct = math.max(0, math.min(100, tonumber(newVal) or 10))
            pcall(function()
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_OverDefPct", _G.Mod_OverDefPct)
                CS.UnityEngine.PlayerPrefs.Save()
            end)
            if overDefTxt and not overDefTxt:Equals(nil) then
                overDefTxt.text = "% Vượt Thủ: " .. tostring(_G.Mod_OverDefPct) .. "%"
            end
        end

        CreateDelayStepBtn("BtnOverDefMinus", "-", 420, function()
            SaveAndRefreshOverDefPct((tonumber(_G.Mod_OverDefPct) or 10) - 1)
        end, 112)
        CreateDelayStepBtn("BtnOverDefPlus", "+", 723, function()
            SaveAndRefreshOverDefPct((tonumber(_G.Mod_OverDefPct) or 10) + 1)
        end, 112)

        local qDelayLblGo = GameObject("QueenDelayLabel")
        qDelayLblGo.transform:SetParent(panelGo.transform, false)
        local qDelayRt = qDelayLblGo:AddComponent(typeof(RectTransform))
        qDelayRt.anchorMin, qDelayRt.anchorMax, qDelayRt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
        qDelayRt.anchoredPosition = Vector2(466, 64)
        qDelayRt.sizeDelta = Vector2(253, 40)
        local qDelayTxt = qDelayLblGo:AddComponent(typeof(Text))
        qDelayTxt.text = "Delay Nữ Hoàng: " .. tostring(_G.Mod_QueenDelaySec) .. "s"
        qDelayTxt.color = Color(0.8, 1, 0.8, 1)
        qDelayTxt.fontSize = 15
        qDelayTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        qDelayTxt.alignment = TextAnchor.MiddleCenter
        qDelayTxt.raycastTarget = false
        if defaultFont then qDelayTxt.font = defaultFont end

        local function SaveAndRefreshQueenDelay(newVal)
            _G.Mod_QueenDelaySec = math.max(1, math.min(300, tonumber(newVal) or 20))
            pcall(function()
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_QueenDelaySec_v2", _G.Mod_QueenDelaySec)
                CS.UnityEngine.PlayerPrefs.Save()
            end)
            if qDelayTxt and not qDelayTxt:Equals(nil) then
                qDelayTxt.text = "Delay Nữ Hoàng: " .. tostring(_G.Mod_QueenDelaySec) .. "s"
            end
        end

        CreateDelayStepBtn("BtnQueenDelayMinus", "-", 420, function()
            SaveAndRefreshQueenDelay((tonumber(_G.Mod_QueenDelaySec) or 20) - 1)
        end)
        CreateDelayStepBtn("BtnQueenDelayPlus", "+", 723, function()
            SaveAndRefreshQueenDelay((tonumber(_G.Mod_QueenDelaySec) or 20) + 1)
        end)

        -- ---------------------------------------------------------------------
        -- NÚT 1: ◀ PREV (Chọn lùi về Account trước)
        -- ---------------------------------------------------------------------
        local btnPrevGo = GameObject("BtnPrevAcc")
        btnPrevGo.transform:SetParent(panelGo.transform, false)
        local bpRt = btnPrevGo:AddComponent(typeof(RectTransform))
        bpRt.anchorMin = Vector2(0, 0)
        bpRt.anchorMax = Vector2(0, 0)
        bpRt.pivot = Vector2(0, 0)
        bpRt.anchoredPosition = Vector2(15, 14)
        bpRt.sizeDelta = Vector2(85, 42)

        local bpImg = btnPrevGo:AddComponent(typeof(Image))
        bpImg.color = Color(0.20, 0.42, 0.72, 1)
        bpImg.raycastTarget = true

        local bpTxtGo = GameObject("Text")
        bpTxtGo.transform:SetParent(btnPrevGo.transform, false)
        local bptRt = bpTxtGo:AddComponent(typeof(RectTransform))
        bptRt.anchorMin, bptRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        bptRt.sizeDelta = Vector2(0, 0)
        local bpTxt = bpTxtGo:AddComponent(typeof(Text))
        bpTxt.text = "◀ PREV"
        bpTxt.color = Color.white
        bpTxt.fontSize = 15
        bpTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        bpTxt.alignment = TextAnchor.MiddleCenter
        bpTxt.raycastTarget = false
        if defaultFont then bpTxt.font = defaultFont end

        local bpBtn = btnPrevGo:AddComponent(typeof(Button))
        bpBtn.targetGraphic = bpImg
        bpBtn.onClick:AddListener(function()
            SelectAccountIndex(-1)
        end)

        -- ---------------------------------------------------------------------
        -- NÚT 2: NEXT ▶ (Chọn tiến sang Account tiếp theo)
        -- ---------------------------------------------------------------------
        local btnNextGo = GameObject("BtnNextAcc")
        btnNextGo.transform:SetParent(panelGo.transform, false)
        local bnRt = btnNextGo:AddComponent(typeof(RectTransform))
        bnRt.anchorMin = Vector2(0, 0)
        bnRt.anchorMax = Vector2(0, 0)
        bnRt.pivot = Vector2(0, 0)
        bnRt.anchoredPosition = Vector2(108, 14)
        bnRt.sizeDelta = Vector2(85, 42)

        local bnImg = btnNextGo:AddComponent(typeof(Image))
        bnImg.color = Color(0.20, 0.42, 0.72, 1)
        bnImg.raycastTarget = true

        local bnTxtGo = GameObject("Text")
        bnTxtGo.transform:SetParent(btnNextGo.transform, false)
        local bntRt = bnTxtGo:AddComponent(typeof(RectTransform))
        bntRt.anchorMin, bntRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        bntRt.sizeDelta = Vector2(0, 0)
        local bnTxt = bnTxtGo:AddComponent(typeof(Text))
        bnTxt.text = "NEXT ▶"
        bnTxt.color = Color.white
        bnTxt.fontSize = 15
        bnTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        bnTxt.alignment = TextAnchor.MiddleCenter
        bnTxt.raycastTarget = false
        if defaultFont then bnTxt.font = defaultFont end

        local bnBtn = btnNextGo:AddComponent(typeof(Button))
        bnBtn.targetGraphic = bnImg
        bnBtn.onClick:AddListener(function()
            SelectAccountIndex(1)
        end)

        -- ---------------------------------------------------------------------
        -- NÚT 3: LOGIN (Đăng nhập vào Account đang chọn)
        -- ---------------------------------------------------------------------
        local btnLoginGo = GameObject("BtnLoginAcc")
        btnLoginGo.transform:SetParent(panelGo.transform, false)
        local blRt = btnLoginGo:AddComponent(typeof(RectTransform))
        blRt.anchorMin = Vector2(0, 0)
        blRt.anchorMax = Vector2(0, 0)
        blRt.pivot = Vector2(0, 0)
        blRt.anchoredPosition = Vector2(203, 14)
        blRt.sizeDelta = Vector2(110, 42)

        local blImg = btnLoginGo:AddComponent(typeof(Image))
        blImg.color = Color(0.15, 0.55, 0.65, 1)
        blImg.raycastTarget = true

        local blTxtGo = GameObject("Text")
        blTxtGo.transform:SetParent(btnLoginGo.transform, false)
        local bltRt = blTxtGo:AddComponent(typeof(RectTransform))
        bltRt.anchorMin, bltRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        bltRt.sizeDelta = Vector2(0, 0)
        local blTxt = blTxtGo:AddComponent(typeof(Text))
        blTxt.text = "LOGIN"
        blTxt.color = Color.white
        blTxt.fontSize = 15
        blTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        blTxt.alignment = TextAnchor.MiddleCenter
        blTxt.raycastTarget = false
        if defaultFont then blTxt.font = defaultFont end

        local blBtn = btnLoginGo:AddComponent(typeof(Button))
        blBtn.targetGraphic = blImg
        blBtn.onClick:AddListener(function()
            LoginCurrentSelectedAccount()
        end)

        -- ---------------------------------------------------------------------
        -- NÚT 4: START / PAUSE Ở BÊN PHẢI NÚT LOGIN
        -- ---------------------------------------------------------------------
        local btmBotBtnGo = GameObject("BottomBotActionBtn")
        btmBotBtnGo.transform:SetParent(panelGo.transform, false)
        local bbbRt = btmBotBtnGo:AddComponent(typeof(RectTransform))
        bbbRt.anchorMin = Vector2(0, 0)
        bbbRt.anchorMax = Vector2(0, 0)
        bbbRt.pivot = Vector2(0, 0)
        bbbRt.anchoredPosition = Vector2(323, 14)
        bbbRt.sizeDelta = Vector2(145, 42)

        local bbbImg = btmBotBtnGo:AddComponent(typeof(Image))
        bbbImg.color = Color(0.18, 0.62, 0.18, 1)
        bbbImg.raycastTarget = true

        local bbbTxtGo = GameObject("Text")
        bbbTxtGo.transform:SetParent(btmBotBtnGo.transform, false)
        local bbbtRt = bbbTxtGo:AddComponent(typeof(RectTransform))
        bbbtRt.anchorMin = Vector2(0, 0)
        bbbtRt.anchorMax = Vector2(1, 1)
        bbbtRt.sizeDelta = Vector2(0, 0)
        local bbbTxt = bbbTxtGo:AddComponent(typeof(Text))
        bbbTxt.text = "▶ BẮT ĐẦU"
        bbbTxt.color = Color.white
        bbbTxt.fontSize = 15
        bbbTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        bbbTxt.alignment = TextAnchor.MiddleCenter
        bbbTxt.raycastTarget = false
        if defaultFont then bbbTxt.font = defaultFont end

        _G.ModUpdatePanelBotBtn = function()
            if bbbTxt and not bbbTxt:Equals(nil) and bbbImg and not bbbImg:Equals(nil) then
                if _G.Bot_Running then
                    bbbTxt.text = "⏸ TẠM DỪNG"
                    bbbImg.color = Color(0.85, 0.20, 0.20, 1)
                else
                    bbbTxt.text = "▶ BẮT ĐẦU"
                    bbbImg.color = Color(0.18, 0.62, 0.18, 1)
                end
            end
            if _G.Mod_UpdateServerStatusUI then _G.Mod_UpdateServerStatusUI() end
        end

        local bbbBtn = btmBotBtnGo:AddComponent(typeof(Button))
        bbbBtn.targetGraphic = bbbImg
        bbbBtn.onClick:AddListener(function()
            if _G.ToggleAutoFarmBot then
                _G.ToggleAutoFarmBot()
            elseif _G.StartAutoFarmBot then
                _G.StartAutoFarmBot()
            end
            if _G.ModUpdatePanelBotBtn then _G.ModUpdatePanelBotBtn() end
        end)

        -- ---------------------------------------------------------------------
        -- [MOD FEATURE]: NÚT 5: FARM KIM CƯƠNG (BOSS PHÚC LỢI TẦNG 1)
        -- Mô tả: Tự động lặp chu trình vào Room Boss Phúc Lợi Tầng 1, phát hiện
        --        Nữ Hoàng Băng Giá Lv80, auto đánh và đếm số lượng boss tiêu diệt.
        -- ---------------------------------------------------------------------
        local farmKcBtnGo = GameObject("BtnFarmKC")
        farmKcBtnGo.transform:SetParent(panelGo.transform, false)
        local fkcRt = farmKcBtnGo:AddComponent(typeof(RectTransform))
        fkcRt.anchorMin = Vector2(0, 0)
        fkcRt.anchorMax = Vector2(0, 0)
        fkcRt.pivot = Vector2(0, 0)
        fkcRt.anchoredPosition = Vector2(478, 14)
        fkcRt.sizeDelta = Vector2(135, 42)

        local fkcImg = farmKcBtnGo:AddComponent(typeof(Image))
        fkcImg.color = Color(0.85, 0.50, 0.05, 1)
        fkcImg.raycastTarget = true

        local fkcTxtGo = GameObject("Text")
        fkcTxtGo.transform:SetParent(farmKcBtnGo.transform, false)
        local fkctRt = fkcTxtGo:AddComponent(typeof(RectTransform))
        fkctRt.anchorMin, fkctRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        fkctRt.sizeDelta = Vector2(0, 0)
        local fkcTxt = fkcTxtGo:AddComponent(typeof(Text))
        fkcTxt.text = "Farm NH"
        fkcTxt.color = Color.white
        fkcTxt.fontSize = 14
        fkcTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        fkcTxt.alignment = TextAnchor.MiddleCenter
        fkcTxt.raycastTarget = false
        if defaultFont then fkcTxt.font = defaultFont end

        _G.Mod_FarmKCActive = false
        _G.Mod_FarmKCCount = 0

        _G.UpdateFarmKCBtnUI = function()
            pcall(function()
                if not fkcTxt or fkcTxt:Equals(nil) or not fkcImg or fkcImg:Equals(nil) then return end
                if _G.Mod_FarmKCActive then
                    fkcImg.color = Color(0.12, 0.65, 0.45, 1)
                    if _G.Mod_FarmKCCount and _G.Mod_FarmKCCount > 0 then
                        fkcTxt.text = string.format("Farm NH (%d)", _G.Mod_FarmKCCount)
                    else
                        fkcTxt.text = "Farm NH"
                    end
                else
                    fkcImg.color = Color(0.85, 0.50, 0.05, 1)
                    fkcTxt.text = "Farm NH"
                end
            end)
        end

        local fkcBtn = farmKcBtnGo:AddComponent(typeof(Button))
        fkcBtn.targetGraphic = fkcImg
        fkcBtn.onClick:AddListener(function()
            if _G.Bot_Running then return end; _G.Mod_FarmKCActive = not _G.Mod_FarmKCActive
            if _G.Mod_FarmKCActive then
                _G.Mod_FarmKCCount = 0
                if _G.UpdateFarmKCBtnUI then _G.UpdateFarmKCBtnUI() end
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ BẬT FARM NỮ HOÀNG!")
                end
                -- =========================================================================
                -- [MOD FEATURE]: KÍCH HOẠT FARM KIM CƯƠNG NGAY KHI BẤM NÚT (KHÔNG GIỚI HẠN LEVEL)
                -- Mô tả: Do User chủ động bật, lập tức chạy chu trình vào Secret Room săn Boss Phúc Lợi Tầng 1
                -- =========================================================================
                if _G.Bot_Running and not _G.Bot_PauseTask and _G.StartFarmKCRoutine then
                    _G.StartFarmKCRoutine()
                end
                if _G.Bot_Running and not _G.Bot_PauseTask and not _G.Global30sUpgradeTimer and _G.StartGlobal30sUpgradePipeline then
                    _G.StartGlobal30sUpgradePipeline()
                end
            else
                if _G.StopFarmKCRoutine then _G.StopFarmKCRoutine() end
                _G.Mod_FarmKCCount = 0
                if _G.UpdateFarmKCBtnUI then _G.UpdateFarmKCBtnUI() end
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ TẮT FARM NỮ HOÀNG!")
                end
            end
        end)

        -- ---------------------------------------------------------------------
        -- NÚT 6: THOÁT PB Ở GÓC PHẢI DƯỚI MENU MOD
        -- ---------------------------------------------------------------------
        local exitPbBtnGo = GameObject("ExitDungeonGlobalBtn")
        exitPbBtnGo.transform:SetParent(panelGo.transform, false)
        local epbRt = exitPbBtnGo:AddComponent(typeof(RectTransform))
        epbRt.anchorMin = Vector2(0, 0)
        epbRt.anchorMax = Vector2(0, 0)
        epbRt.pivot = Vector2(0, 0)
        epbRt.anchoredPosition = Vector2(623, 14)
        epbRt.sizeDelta = Vector2(142, 42)

        local epbImg = exitPbBtnGo:AddComponent(typeof(Image))
        epbImg.color = Color(0.8, 0.15, 0.15, 0.95)
        epbImg.raycastTarget = true

        local epbTxtGo = GameObject("Text")
        epbTxtGo.transform:SetParent(exitPbBtnGo.transform, false)
        local epbtRt = epbTxtGo:AddComponent(typeof(RectTransform))
        epbtRt.anchorMin, epbtRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        epbtRt.sizeDelta = Vector2(0, 0)
        local epbTxt = epbTxtGo:AddComponent(typeof(Text))
        epbTxt.raycastTarget = false
        epbTxt.text = "<color=#FFFFFF>THOÁT PB</color>"
        epbTxt.fontSize = 15
        epbTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        epbTxt.alignment = TextAnchor.MiddleCenter
        if defaultFont then epbTxt.font = defaultFont end

        local epbBtn = exitPbBtnGo:AddComponent(typeof(Button))
        epbBtn.targetGraphic = epbImg
        epbBtn.onClick:AddListener(function()
            pcall(function()
                if _G.TranScriptController then
                    if _G.TranScriptController.ReqExitInstance then _G.TranScriptController.ReqExitInstance() end
                    if _G.TranScriptController.ReqExitAllGods then _G.TranScriptController.ReqExitAllGods() end
                    if _G.TranScriptController.ReqExitUnionMap then _G.TranScriptController.ReqExitUnionMap() end
                end
                if _G.NetManager and _G.TranScriptMessage and _G.TranScriptMessage.ReqQuitTranScript then
                    _G.NetManager.Send(_G.TranScriptMessage.ReqQuitTranScript)
                end
                _G.Mod_IsRunningInstance = false
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("Đã gửi lệnh thoát phó bản!")
                end
            end)
        end)
        exitPbBtnGo:SetActive(true)
        exitPbBtnGo.transform:SetAsLastSibling()

        -- =========================================================================
        -- [MOD FEATURE]: NÚT ZOOM DỌC BÁM MÉP PHẢI PANEL FARM BOT
        -- Mô tả: Thu phóng kích thước menu theo chu kỳ: x1.0 -> x1.2 -> x1.5 -> x1.0
        -- =========================================================================
        local zoomBtnGo = GameObject("ZoomVerticalBtn")
        zoomBtnGo.transform:SetParent(panelGo.transform, false)

        local zoomRt = zoomBtnGo:AddComponent(typeof(RectTransform))
        zoomRt.anchorMin, zoomRt.anchorMax, zoomRt.pivot = Vector2(1, 0.5), Vector2(1, 0.5), Vector2(1, 0.5)
        zoomRt.anchoredPosition = Vector2(0, 0)
        zoomRt.sizeDelta = Vector2(28, 120)

        local zoomImg = zoomBtnGo:AddComponent(typeof(Image))

        local zoomTxtGo = GameObject("Text")
        zoomTxtGo.transform:SetParent(zoomBtnGo.transform, false)
        local zoomTxtRt = zoomTxtGo:AddComponent(typeof(RectTransform))
        zoomTxtRt.anchorMin, zoomTxtRt.anchorMax = Vector2(0, 0), Vector2(1, 1)
        zoomTxtRt.sizeDelta = Vector2(0, 0)
        local zoomTxt = zoomTxtGo:AddComponent(typeof(Text))
        zoomTxt.raycastTarget = false
        zoomTxt.fontSize = 12
        zoomTxt.fontStyle = CS.UnityEngine.FontStyle.Normal
        zoomTxt.alignment = TextAnchor.MiddleCenter
        if defaultFont then zoomTxt.font = defaultFont end

        local function UpdateZoomVisuals()
            local cur = _G.Mod_MenuScale or 1.0
            if math.abs(cur - 1.2) < 0.05 then
                zoomImg.color = Color(0.15, 0.45, 0.65, 0.95)
                zoomTxt.text = "Z\nO\nO\nM\n\n1.2"
                zoomTxt.color = Color(1, 1, 1, 1)
            elseif math.abs(cur - 1.5) < 0.05 then
                zoomImg.color = Color(0.75, 0.45, 0.1, 0.95)
                zoomTxt.text = "Z\nO\nO\nM\n\n1.5"
                zoomTxt.color = Color(1, 1, 1, 1)
            else
                zoomImg.color = Color(0.2, 0.2, 0.2, 0.9)
                zoomTxt.text = "Z\nO\nO\nM\n\n1.0"
                zoomTxt.color = Color(0.8, 0.8, 0.8, 1)
            end
            panelGo.transform.localScale = CS.UnityEngine.Vector3(cur, cur, 1)
        end
        UpdateZoomVisuals()

        local zoomBtn = zoomBtnGo:AddComponent(typeof(Button))
        zoomBtn.targetGraphic = zoomImg
        zoomBtn.onClick:AddListener(function()
            local cur = _G.Mod_MenuScale or 1.0
            local nextScale = 1.0
            if math.abs(cur - 1.0) < 0.05 then
                nextScale = 1.2
            elseif math.abs(cur - 1.2) < 0.05 then
                nextScale = 1.5
            else
                nextScale = 1.0
            end
            _G.Mod_MenuScale = nextScale
            pcall(function()
                CS.UnityEngine.PlayerPrefs.SetFloat("Mod_MenuScale", nextScale)
                CS.UnityEngine.PlayerPrefs.Save()
            end)
            UpdateZoomVisuals()
        end)
        zoomBtnGo.transform:SetAsLastSibling()

        -- =========================================================================
        -- [MOD FEATURE]: FARM KC - PANEL MOI "HE THONG FARM BOT TU DONG"
        -- Mo ta: Ve lai toan bo mat panel theo giao dien moi. TAT CA thanh phan
        --        cu CHI BI AN (SetActive(false)), KHONG xoa dong nao - muon bat
        --        lai thi goi _G.Mod_FarmKc_HienPanelCu().
        --        Luong: nhap Tai khoan + Mat khau -> KIEM TRA DANG NHAP
        --               -> goi /api/v1/farm/jobs (ky username+password)
        --               -> web tra danh sach cong viec, moi viec co jobCode
        --               -> moi cong viec hien thanh MOT nut server o luoi duoi
        --               -> bam chon -> tu dien Dai Acc STT + nap acc tu DB.
        -- =========================================================================
        pcall(function()
            -- ---------------------------------------------------------------
            -- An thanh phan cu THEO TEN, khong theo danh sach chup mot lan.
            -- Lam vay thi goi lai luc nao cung dung, ke ca khi co doan code
            -- khac bat lai hoac tao them widget cu sau nay.
            -- Giu lai: cac widget moi (ten bat dau bang "Fkc").
            -- Nut ZOOM doc cung an - chuc nang da chuyen vao nut KICH THUOC.
            -- ---------------------------------------------------------------
            local function LaPhanMoi(ten)
                return string.sub(ten, 1, 3) == "Fkc"
            end

            local function AnPhanCu(hienLai)
                pcall(function()
                    local n = panelGo.transform.childCount
                    for i = 0, n - 1 do
                        local tr = panelGo.transform:GetChild(i)
                        if tr and not tr:Equals(nil) then
                            local ten = tostring(tr.name)
                            if not LaPhanMoi(ten) then
                                pcall(function() tr.gameObject:SetActive(hienLai == true) end)
                            end
                        end
                    end
                end)
            end
            _G.Mod_FarmKc_AnPhanCu = function() AnPhanCu(false) end
            _G.Mod_FarmKc_HienPanelCu = function(hien) AnPhanCu(hien ~= false) end
            AnPhanCu(false)

            -- ---------- Tien ich ve ----------
            local MAU_NEN_O   = Color(0.10, 0.12, 0.16, 1)
            local MAU_VIEN    = Color(0.20, 0.24, 0.30, 1)
            local MAU_CHU     = Color(0.85, 0.88, 0.92, 1)
            local MAU_MO      = Color(0.55, 0.60, 0.68, 1)

            -- =========================================================
            -- [MOD FEATURE]: DANH CHO 120px DUOI DAY PANEL CHO 2 HANG NUT
            -- Panel cao 590 -> 710. Moi widget cu tu dich len 120 nho DY,
            -- khong phai sua tay hang tram toa do. Hai hang nut moi o day
            -- truyen boQuaDY = true de dung toa do that (18 va 72).
            -- =========================================================
            local DY = 180
            local function YY(y, boQuaDY)
                if boQuaDY then return y end
                return y + DY
            end

            local function Khung(ten, x, y, w, h, mau, boQuaDY)
                local go = GameObject(ten)
                go.transform:SetParent(panelGo.transform, false)
                local rt = go:AddComponent(typeof(RectTransform))
                rt.anchorMin, rt.anchorMax, rt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
                rt.anchoredPosition = Vector2(x, YY(y, boQuaDY))
                rt.sizeDelta = Vector2(w, h)
                local img = go:AddComponent(typeof(Image))
                img.color = mau or MAU_NEN_O
                img.raycastTarget = false
                return go, img, rt
            end

            local function Chu(ten, x, y, w, h, noiDung, co, mau, canh, boQuaDY)
                local go = GameObject(ten)
                go.transform:SetParent(panelGo.transform, false)
                local rt = go:AddComponent(typeof(RectTransform))
                rt.anchorMin, rt.anchorMax, rt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
                rt.anchoredPosition = Vector2(x, YY(y, boQuaDY))
                rt.sizeDelta = Vector2(w, h)
                local t = go:AddComponent(typeof(Text))
                t.text = noiDung or ""
                t.fontSize = co or 13
                t.color = mau or MAU_CHU
                t.alignment = canh or TextAnchor.MiddleLeft
                t.raycastTarget = false
                if defaultFont then t.font = defaultFont end
                return t
            end

            local function Nut(ten, x, y, w, h, nhan, mauNen, mauChu, co, onClick, boQuaDY)
                local go = GameObject(ten)
                go.transform:SetParent(panelGo.transform, false)
                local rt = go:AddComponent(typeof(RectTransform))
                rt.anchorMin, rt.anchorMax, rt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
                rt.anchoredPosition = Vector2(x, YY(y, boQuaDY))
                rt.sizeDelta = Vector2(w, h)
                local img = go:AddComponent(typeof(Image))
                img.color = mauNen
                img.raycastTarget = true
                local tGo = GameObject("Text")
                tGo.transform:SetParent(go.transform, false)
                local tRt = tGo:AddComponent(typeof(RectTransform))
                tRt.anchorMin, tRt.anchorMax, tRt.sizeDelta = Vector2(0, 0), Vector2(1, 1), Vector2(0, 0)
                local t = tGo:AddComponent(typeof(Text))
                t.text = nhan
                t.fontSize = co or 13
                t.color = mauChu or Color.white
                t.alignment = TextAnchor.MiddleCenter
                t.raycastTarget = false
                if defaultFont then t.font = defaultFont end
                local b = go:AddComponent(typeof(Button))
                b.targetGraphic = img
                if onClick then b.onClick:AddListener(onClick) end
                return go, img, t
            end

            -- =========================================================
            -- [MOD FEATURE]: FARM KC - GIAO DIEN v2 (THE / CARD)
            -- Bo cuc (toa do tinh tu DUOI len, panel 780 x 590):
            --   552-590 thanh tieu de  | 486-540 the dang nhap
            --   452     tieu de luoi   | 380-446 luoi viec (4 cot x 2 hang)
            --   324-368 the dai acc    |  86-312 the trang thai
            --    18- 70 hang nut chinh
            -- Nen the ve TRUOC cac widget khac de nam phia sau.
            -- =========================================================
            local function The(ten, x, y, w, h)
                Khung(ten .. "Vien", x, y, w, h, MAU_VIEN)
                Khung(ten, x + 1, y + 1, w - 2, h - 2, MAU_NEN_O)
            end

            -- ---------- 1) Thanh tieu de ----------
            Khung("FkcHdrNen", 0, 412, 880, 38, Color(0.06, 0.07, 0.09, 1))
            Khung("FkcHdrVach", 0, 412, 880, 1, MAU_VIEN)
            Chu("FkcHdrVer", 14, 416, 90, 30, "v2.0-MVP", 11, MAU_MO)
            -- [MOD FEATURE]: hien ID MAY + nut doi, de tach 2 gia lap nhan ban
            -- (nhan ban cung anh dia -> trung ID -> cay trung tai khoan)
            local lblDeviceId = Chu("FkcHdrDev", 104, 416, 230, 30, "", 10,
                Color(0.45, 0.50, 0.58, 1))
            pcall(function()
                lblDeviceId.text = "Máy: " .. string.sub(tostring(_G.FarmKc_DeviceId()), 1, 22)
            end)
            Nut("FkcBtnDoiDev", 338, 420, 86, 22, "ĐỔI ID MÁY",
                Color(0.30, 0.22, 0.42, 1), Color(0.80, 0.75, 0.90, 1), 9, function()
                    if _G.Bot_Running then
                        if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                            _G.FloatingWordUtility.QuickMsg("ĐANG CHẠY - BẤM KẾT THÚC TRƯỚC KHI ĐỔI ID MÁY!")
                        end
                        return
                    end
                    local moi = _G.FarmKc_DoiDeviceId and _G.FarmKc_DoiDeviceId() or ""
                    pcall(function()
                        lblDeviceId.text = "Máy: " .. string.sub(tostring(moi), 1, 22)
                    end)
                    if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                        _G.FloatingWordUtility.QuickMsg("ĐÃ ĐỔI ID MÁY - BẤM TẢI LẠI RỒI CHẠY LẠI")
                    end
                end)
            Chu("FkcTitle", 0, 416, 880, 30,
                "=== HỆ THỐNG FARM BOT TỰ ĐỘNG - MU VĨNH HẰNG ===",
                16, Color(1, 0.88, 0.45, 1), TextAnchor.MiddleCenter)
            Chu("FkcHdrApi", 700, 416, 166, 30, "", 11,
                Color(0.35, 0.75, 0.95, 1), TextAnchor.MiddleRight)

            The("FkcTheDN", 12, 346, 856, 54)
            The("FkcTheDai", 12, 184, 856, 44)
            The("FkcTheTT", 12, 0, 856, 184)  -- [MOD FEATURE] bo 42px trong o day

            -- ---------- 2) Hang dang nhap ----------
            Chu("FkcLblTk", 24, 358, 80, 30, "Username:", 13, MAU_CHU)
            local savedUser, savedPass = "", ""
            pcall(function()
                savedUser = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_WebUsername", "")
                savedPass = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_WebPassword", "")
            end)
            local inTk = CreateSafeInputField(panelGo, "FkcInTk", 0, 0, 150, 30, savedUser, false)
            local inMk = CreateSafeInputField(panelGo, "FkcInMk", 0, 0, 130, 30, savedPass, false)

            local function DatO(ten, x, y, w, h)
                pcall(function()
                    local tr = panelGo.transform:Find(ten)
                    if not tr or tr:Equals(nil) then return end
                    local rt = tr:GetComponent(typeof(RectTransform))
                    rt.anchorMin, rt.anchorMax, rt.pivot = Vector2(0, 0), Vector2(0, 0), Vector2(0, 0)
                    rt.anchoredPosition = Vector2(x, YY(y))
                    rt.sizeDelta = Vector2(w, h)
                end)
            end
            DatO("FkcInTk", 104, 358, 200, 30)
            Chu("FkcLblMk", 316, 358, 74, 30, "Password:", 13, MAU_CHU)
            DatO("FkcInMk", 390, 358, 180, 30)
            pcall(function()
                inMk.contentType = CS.UnityEngine.UI.InputField.ContentType.Password
            end)
            -- Giu tuong thich voi luong cu (doc username web)
            _G.Mod_FarmKc_WebUserInput = inTk

            local lblTrangThaiDN = Chu("FkcLblLoginState", 748, 358, 114, 30,
                "• Chưa xác thực", 11, Color(1, 0.75, 0.3, 1))

            -- ---------- 3) Hang so luong tai khoan muon cay ----------
            -- [MOD FEATURE]: KHACH TU CHON SO LUONG, KHONG CON DAI STT
            -- Mod khong quan tam acc nao - chi noi "toi muon cay N acc", server
            -- tu boc N acc con tu do trong kho cua khach va giu lai cho may nay.
            Chu("FkcLblSL", 24, 192, 150, 28, "Số tài khoản muốn cày:", 13, MAU_CHU)
            local SL_MIN, SL_MAX = 1, 500
            _G.Mod_FarmKc_SoLuong = tonumber(_G.Mod_FarmKc_SoLuong) or 0
            pcall(function()
                local l = CS.UnityEngine.PlayerPrefs.GetInt("Mod_FarmKc_SoLuong", 0)
                if (tonumber(l) or 0) > 0 then _G.Mod_FarmKc_SoLuong = tonumber(l) end
            end)

            local txtSoLuong
            -- [MOD FEATURE]: so luong KHONG duoc vuot qua so acc con trong kho
            -- cua may chu dang chon. Nhap 10 ma kho con 5 -> tu keo ve 5.
            _G.Mod_FarmKc_KhoConLai = 0
            -- Tran = so acc con lai cua may chu DANG CHON, doc thang tu _G
            -- (khong cho CapNhat gan ho - CapNhat co the thuoc bo closure khac)
            local function TranSoLuong()
                local j = _G.Mod_FarmKc_Job
                if not j then return 0 end
                local c = tonumber(j.conLai)
                if c == nil then
                    c = math.max(0, (tonumber(j.tongAcc) or 0) - (tonumber(j.daXong) or 0))
                end
                return c
            end
            _G.Mod_FarmKc_TranSoLuong = TranSoLuong

            local function DatSoLuong(v)
                local n = math.max(SL_MIN, math.min(SL_MAX, tonumber(v) or SL_MIN))
                local kho = TranSoLuong()
                if kho > 0 and n > kho then
                    n = kho
                    if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                        _G.FloatingWordUtility.QuickMsg(
                            string.format("MÁY CHỦ NÀY CHỈ CÒN %d TÀI KHOẢN CHƯA CÀY", kho))
                    end
                end
                _G.Mod_FarmKc_SoLuong = n
                pcall(function()
                    CS.UnityEngine.PlayerPrefs.SetInt("Mod_FarmKc_SoLuong", n)
                    CS.UnityEngine.PlayerPrefs.Save()
                end)
                pcall(function()
                    if txtSoLuong and not txtSoLuong:Equals(nil) then
                        txtSoLuong.text = tostring(n)
                    end
                end)
                -- [MOD FEATURE]: doi so luong -> cap nhat NGAY moi con so ben duoi,
                -- va huy xac nhan dang cho (so da khac roi)
                if _G.Mod_FarmKc_ChoXacNhan then
                    _G.Mod_FarmKc_ChoXacNhan = false
                    if _G.Mod_FarmKc_CapNhatNutChay then pcall(_G.Mod_FarmKc_CapNhatNutChay) end
                end
                if _G.Mod_FarmKc_CapNhatPanel then pcall(_G.Mod_FarmKc_CapNhatPanel) end

            end

            Nut("FkcSLTru", 180, 192, 34, 28, "−",
                Color(0.22, 0.24, 0.30, 1), Color.white, 17, function()
                    DatSoLuong((tonumber(_G.Mod_FarmKc_SoLuong) or 1) - 1)
                end)
            Khung("FkcOSL", 216, 192, 68, 28, Color(0.22, 0.24, 0.28, 1))
            txtSoLuong = Chu("FkcTxtSL", 216, 192, 68, 28,
                tostring(_G.Mod_FarmKc_SoLuong > 0 and _G.Mod_FarmKc_SoLuong or "--"),
                14, Color(0.55, 0.92, 1.0, 1), TextAnchor.MiddleCenter)
            Nut("FkcSLCong", 286, 192, 34, 28, "+",
                Color(0.22, 0.24, 0.30, 1), Color.white, 17, function()
                    DatSoLuong((tonumber(_G.Mod_FarmKc_SoLuong) or 0) + 1)
                end)
            -- Buoc nhay 10 cho nhanh
            Nut("FkcSLTru10", 324, 192, 42, 28, "−10",
                Color(0.18, 0.20, 0.25, 1), Color(0.75, 0.80, 0.88, 1), 11, function()
                    DatSoLuong((tonumber(_G.Mod_FarmKc_SoLuong) or 10) - 10)
                end)
            Nut("FkcSLCong10", 368, 192, 42, 28, "+10",
                Color(0.18, 0.20, 0.25, 1), Color(0.75, 0.80, 0.88, 1), 11, function()
                    DatSoLuong((tonumber(_G.Mod_FarmKc_SoLuong) or 0) + 10)
                end)

            local lblGoiCap = Chu("FkcLblGoiCap", 420, 192, 240, 28,
                "(Chưa biết còn bao nhiêu)", 11, MAU_MO)

            -- ---------- 4) Hang tien do ----------
            -- [MOD FEATURE]: FARM KC - 2 DONG MUC TIEU (Lv50 / Lv200), cao 44
            -- Dong 1: Job | Tien do (trai) - Trang thai (phai)
            local lblJob = Chu("FkcLblJob", 24, 150, 570, 26,
                "Job: -- | Tiến độ: 0/0 (0%)", 13, MAU_CHU)
            pcall(function() lblJob.supportRichText = true end)
            local lblTrangThai = Chu("FkcLblState", 600, 150, 256, 26,
                "", 12, Color(0.45, 0.85, 0.95, 1), TextAnchor.MiddleRight)
            Khung("FkcVach1", 24, 144, 832, 1, MAU_VIEN)
            local lblMucTieu = Chu("FkcLblMucTieu", 24, 64, 832, 46,
                "Mục tiêu: -- | Acc: 0/0/0", 12, Color(0.85, 0.88, 0.92, 1))
            pcall(function() lblMucTieu.supportRichText = true end)
            Khung("FkcThanhNen", 24, 48, 832, 8, Color(0.18, 0.20, 0.25, 1))
            local _, imgThanh, rtThanh = Khung("FkcThanhChay", 24, 48, 1, 8, Color(0.25, 0.70, 0.95, 1))
            local lblTacVu = Chu("FkcLblTask", 24, 12, 570, 26,
                "Tác vụ: Đang chờ lệnh...", 11, MAU_MO)
            -- [MOD FEATURE]: DEM NGUOC KHI SERVER CHAN DANG NHAP (doc tu Main.lua)
            local lblCho = Chu("FkcLblCho", 600, 12, 256, 26, "", 11,
                Color(1, 0.65, 0.30, 1), TextAnchor.MiddleRight)
            Khung("FkcVach2", 24, 0, 832, 1, MAU_VIEN)

            -- [MOD FEATURE]: DONG NICK DANG CHAY - hien ro acc nao dang cay de theo doi
            local lblNick = Chu("FkcLblNick", 24, 114, 832, 26,
                "Đang chạy: --", 14, Color(0.45, 0.90, 1, 1))
            pcall(function()
                lblNick.supportRichText = true
                lblNick.fontStyle = CS.UnityEngine.FontStyle.Bold
            end)

            -- ---------- 5) Luoi server = danh sach cong viec ----------
            -- [MOD FEATURE]: MOD CHO KHACH TU CAY - khong phai "viec duoc giao"
            local lblTieuDeKhu = Chu("FkcLblServer", 14, 312, 660, 24,
                "<b>THIẾT LẬP PHIÊN CÀY</b>  <color=#64748b>— chọn chế độ, máy chủ và số tài khoản muốn cày</color>",
                12, Color(0.78, 0.82, 0.88, 1))
            pcall(function() lblTieuDeKhu.supportRichText = true end)
            local lblTongJob = Chu("FkcLblTongJob", 600, 312, 160, 24,
                "", 12, MAU_MO, TextAnchor.MiddleRight)
            -- O "Server" trong the dai acc
            Khung("FkcOServer", 666, 192, 190, 28, Color(0.16, 0.18, 0.22, 1))
            local lblCauHinh = Chu("FkcLblCfg", 666, 192, 190, 28,
                "Server: --", 12, MAU_MO, TextAnchor.MiddleCenter)

            -- =========================================================
            -- [MOD FEATURE]: DUNG BIEN TOAN CUC, KHONG DUNG LOCAL
            -- Panel duoc dung lai moi lan InitEmmyluaDebug chay -> moi lan mot
            -- bo closure. Bien local bi ket o bo cu khien nut bam (bo moi) va
            -- dong trang thai (bo cu) noi hai dang khac nhau. Dua ra _G thi moi
            -- bo deu doc cung mot cho, khong the lech nua.
            -- =========================================================
            _G.Mod_FarmKc_DsViec = _G.Mod_FarmKc_DsViec or {}
            local nutViec = {}
            -- [MOD FEATURE]: FARM KC - HANG DOI NHIEU VIEC
            -- hangDoi giu cac jobCode da chon theo DUNG THU TU bam.
            -- Viec dau hang doi la viec dang chay; xong thi bo ra, sang viec ke.
            local hangDoi = {}
            local function ViTriTrongHangDoi(ma)
                for k, v in ipairs(hangDoi) do
                    if v == ma then return k end
                end
                return nil
            end
            _G.Mod_FarmKc_HangDoi = hangDoi

            local function DonNutViec()
                for _, go in ipairs(nutViec) do
                    pcall(function()
                        if go and not go:Equals(nil) then CS.UnityEngine.Object.Destroy(go) end
                    end)
                end
                nutViec = {}
            end

            -- ---------- 6) Cap nhat thong tin hien thi ----------
            -- ---------- 6) Cap nhat thong tin hien thi ----------
            -- =================================================================
            -- [MOD FEATURE]: MOI PHAN MOT pcall RIENG
            -- Truoc day ca khoi nam trong MOT pcall: chi can mot loi nho o giua
            -- (vd mot widget da bi huy) la TAT CA cac dong phia sau ngung cap
            -- nhat, panel dung yen ma khong bao gi -> rat kho lan ra.
            -- Nay tach nho: hong phan nao chi mat phan do.
            -- =================================================================
            local function DinhDangPhut(giay)
                giay = math.max(0, math.floor(tonumber(giay) or 0))
                if giay < 60 then return string.format("%ds", giay) end
                return string.format("%dp%02ds", math.floor(giay / 60), giay % 60)
            end

            local function CapNhat()
                AnPhanCu(false)

                local v = _G.Mod_FarmKc_Job

                -- ----- Hang so luong: tran va cau hinh may chu -----
                pcall(function()
                    if v then
                        local conLai = tonumber(v.conLai)
                            or math.max(0, (tonumber(v.tongAcc) or 0) - (tonumber(v.daXong) or 0))
                        _G.Mod_FarmKc_KhoConLai = conLai
                        lblGoiCap.text = string.format("(tối đa %d)", conLai)
                        lblCauHinh.text = string.format("S%s · Lv%s",
                            tostring(v.serverId or "--"), tostring(v.farmLevel or "--"))
                        -- khach nhap vuot kho -> keo ve dung tran
                        if conLai > 0 and (tonumber(_G.Mod_FarmKc_SoLuong) or 0) > conLai then
                            _G.Mod_FarmKc_SoLuong = conLai
                            CS.UnityEngine.PlayerPrefs.SetInt("Mod_FarmKc_SoLuong", conLai)
                            CS.UnityEngine.PlayerPrefs.Save()
                            if txtSoLuong and not txtSoLuong:Equals(nil) then
                                txtSoLuong.text = tostring(conLai)
                            end
                        end
                    else
                        _G.Mod_FarmKc_KhoConLai = 0
                        lblGoiCap.text = "(chưa chọn máy chủ)"
                        lblCauHinh.text = "Server: --"
                    end
                end)

                -- ----- Gom so lieu cua phien -----
                local ds = _G.Mod_FarmKc_WebAccounts
                local tenAcc, sttAcc = "", "?"
                local lvHienTai, lvCan = 0, 0
                -- =========================================================
                -- [MOD FEATURE]: SO KHACH DANG CHON LA NGUON CHINH
                -- Dang chay -> lay so acc THUC SU da nap cho phien (SoAccPhien).
                -- Chua chay -> lay so khach VUA CHON (SoLuong), de bam +/- la
                -- moi con so ben duoi doi theo ngay. Truoc day uu tien
                -- SoAccPhien nen van hien so cua phien chay TRUOC do.
                -- =========================================================
                local tongPhien = 0
                if _G.Bot_Running then
                    tongPhien = tonumber(_G.Mod_FarmKc_SoAccPhien) or 0
                end
                if tongPhien <= 0 then tongPhien = tonumber(_G.Mod_FarmKc_SoLuong) or 0 end
                if tongPhien <= 0 then tongPhien = tonumber(_G.Mod_FarmKc_KhoConLai) or 0 end
                local daXong = 0
                if _G.Bot_Running then
                    daXong = math.min(tongPhien, tonumber(_G.Mod_FarmKc_PhienDaChay) or 0)
                end
                local conLaiPhien = math.max(0, tongPhien - daXong)

                pcall(function()
                    if ds and #ds > 0 then
                        local idx = math.max(1, math.min(tonumber(_G.CurrentAccountIndex) or 1, #ds))
                        local a = ds[idx]
                        if a and a.account then
                            tenAcc = tostring(a.account)
                            sttAcc = tostring(a.stt or idx)
                        end
                    end
                    if tenAcc == "" then
                        local e = tostring(_G.Bot_ActiveSessionEmail or "")
                        if e == "" or e == "Unknown" then
                            local a = _G.BotAccounts and _G.BotAccounts[_G.CurrentAccountIndex or 1]
                            if a and a.account then e = tostring(a.account) end
                        end
                        if (e == "" or e == "Unknown") and _G.GetCurrentAccount then
                            local a = _G.GetCurrentAccount()
                            if a and a.account then e = tostring(a.account) end
                        end
                        if e ~= "" and e ~= "Unknown" then
                            tenAcc = e
                            sttAcc = tostring(_G.CurrentAccountIndex or "?")
                        end
                    end
                    local me = _G.RoleManager and _G.RoleManager.me
                    lvHienTai = tonumber((me and me.level) or (me and me.data and me.data.level) or 0) or 0
                    lvCan = tonumber(CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetLevel", 0)) or 0
                end)

                local svHien = (v and tostring(v.serverId)) or tostring(_G.TARGET_SERVER_ID or "--")
                local cheDo, mauCheDo = "--", "#64748b"
                if _G.Mod_Farm_InviteMode == "LV200" then
                    cheDo, mauCheDo = "Level 200", "#f472b6"
                elseif _G.Mod_Farm_InviteMode == "LV50" then
                    cheDo, mauCheDo = "Level 50", "#38bdf8"
                end
                local phanTram = 0
                if tongPhien > 0 then phanTram = math.floor((daXong / tongPhien) * 100) end

                -- ----- DONG 1: phien cay + tien do -----
                pcall(function()
                    local lvPhien = (_G.Mod_Farm_InviteMode == "LV200") and "Lv200" or "Lv50"
                    if v then lvPhien = (tonumber(v.farmLevel) == 200) and "Lv200" or "Lv50" end
                    if v or _G.Bot_Running then
                        lblJob.text = string.format(
                            "Phiên cày: <color=#ffd166>%s · S%s</color>   <color=#475569>|</color>   Tiến độ: <color=#4ade80>%d</color><color=#64748b>/</color><color=#e2e8f0>%d</color> <color=#94a3b8>(%d%%)</color>",
                            lvPhien, svHien, daXong, tongPhien, phanTram)
                    else
                        lblJob.text = "<color=#64748b>Chọn một máy chủ phía trên để bắt đầu</color>"
                    end
                end)

                -- ----- DONG 2: acc dang chay -----
                pcall(function()
                    if tenAcc ~= "" then
                        lblNick.text = string.format(
                            "Đang chạy: <color=#94a3b8>#%s</color> <color=#7dd3fc>%s</color>   <color=#64748b>|</color>   Cày Lv: <color=#4ade80>%d</color><color=#64748b>/</color><color=#ffd166>%d</color>   <color=#64748b>|</color>   Chế độ: <color=%s>%s</color>",
                            sttAcc, tenAcc, lvHienTai, lvCan, mauCheDo, cheDo)
                    elseif _G.Bot_Running then
                        lblNick.text = "<color=#fbbf24>Đang vào game...</color>"
                    else
                        lblNick.text = "<color=#64748b>Chưa chạy</color>"
                    end
                end)

                -- ----- DONG 3: thong ke phien + thoi gian -----
                pcall(function()
                    local thoiGianAcc = DinhDangPhut(_G.Mod_CurrentSessionSec or 0)
                    -- [MOD FEATURE]: web chi doi `conLai` khi bam TAI LAI, nen
                    -- phai tru them so acc vua cay xong trong phien nay thi con
                    -- so moi dung thuc te.
                    --   kho hien tai = kho luc tai ve - da xong trong phien
                    --   sau phien    = kho luc tai ve - TOAN BO so da dat
                    local khoGoc = tonumber(_G.Mod_FarmKc_KhoConLai) or 0
                    local kho = math.max(0, khoGoc - daXong)
                    local khoSauPhien = math.max(0, khoGoc - tongPhien)
                    lblMucTieu.text = string.format(
                        "Hoàn thành <color=#4ade80>%d</color>  <color=#475569>·</color>  Còn lại <color=#fbbf24>%d</color>  <color=#475569>·</color>  Tổng đã đặt <color=#e2e8f0>%d</color>   <color=#475569>|</color>   Máy chủ <color=#ffd166>%s</color>"
                        .. "\n<color=#64748b>Kho còn</color> <color=#38bdf8>%d</color> <color=#64748b>· chạy xong phiên này còn</color> <color=#38bdf8>%d</color>   <color=#475569>|</color>   <color=#64748b>Thời gian tài khoản này:</color> <color=#cbd5e1>%s</color>%s",
                        daXong, conLaiPhien, tongPhien, svHien,
                        kho, khoSauPhien, thoiGianAcc,
                        ((tonumber(_G.Mod_FarmKc_SoChoNguoiMoi) or 0) > 0)
                            and string.format("   <color=#475569>|</color>   <color=#a78bfa>%d acc chỉ vào kiểm tra lượt mời</color>",
                                tonumber(_G.Mod_FarmKc_SoChoNguoiMoi))
                            or "")
                end)

                -- ----- Thanh tien do -----
                pcall(function()
                    rtThanh.sizeDelta = Vector2(math.max(1, 832 * (phanTram / 100)), 8)
                end)

                -- ----- Dem nguoc khi server chan dang nhap -----
                pcall(function()
                    local conCho = tonumber(_G.FarmKc_SdkConGiay) or 0
                    if _G.FarmKc_DangChoSdk and conCho > 0 then
                        lblCho.text = string.format("[!] Server chặn đăng nhập · thử lại sau %d:%02d (lần %d)",
                            math.floor(conCho / 60), conCho % 60, tonumber(_G.FarmKc_SdkLoiDem) or 0)
                    else
                        lblCho.text = ""
                    end
                end)

                -- ----- Dong Tac vu: khi KHONG chay thi phan anh cau hinh hien tai -----
                -- (dang chay thi de nguyen thong bao cua luong farm, khong de len)
                pcall(function()
                    if _G.Bot_Running then return end
                    if v then
                        lblTacVu.text = string.format(
                            "Tác vụ: Máy chủ này còn %d tài khoản chưa cày · phiên này cày %d",
                            math.max(0, (tonumber(_G.Mod_FarmKc_KhoConLai) or 0) - daXong), tongPhien)
                    end
                end)

                -- ----- Nhan trang thai -----
                pcall(function()
                    if _G.Bot_Running then
                        lblTrangThai.text = "Đang chạy..."
                        lblTrangThai.color = Color(0.45, 0.95, 0.5, 1)
                    elseif v then
                        lblTrangThai.text = "Sẵn sàng"
                        lblTrangThai.color = Color(0.45, 0.85, 0.95, 1)
                    else
                        lblTrangThai.text = ""
                    end
                end)
            end
            _G.Mod_FarmKc_CapNhatPanel = CapNhat

            -- =========================================================
            -- [MOD FEATURE]: TU LAM MOI PANEL MOI GIAY
            -- Mo ta: Bot chay sang acc khac / len level thi panel tu hien dung,
            --        khong can bam gi. Dong thoi an lai widget cu (Delay Nu
            --        Hoang...) neu co doan code nao bat lai. Panel dang an thi
            --        bo qua cho nhe.
            -- =========================================================
            -- =========================================================
            -- [MOD FEATURE]: VONG LAP PHAI GOI BAN CAPNHAT MOI NHAT
            -- Panel co the duoc dung lai nhieu lan (InitEmmyluaDebug chay lai).
            -- Moi lan tao ra mot bo closure MOI, nhung vong lap lai bi khoa boi
            -- `if not _G.Mod_FarmKc_PanelLoop` nen van giu CapNhat cua lan DAU
            -- -> no doc `_G.Mod_FarmKc_Job` cua instance cu (luon nil), trong khi
            -- cac nut tren man hinh lai thuoc instance moi. Hau qua: the server
            -- sang XANH LA (da chon) ma dong trang thai van bao "chua chon".
            -- Nay goi qua bien toan cuc -> luon la ban CapNhat moi nhat.
            -- =========================================================
            -- =========================================================
            -- [MOD FEATURE]: TU LAM MOI SO LIEU MAY CHU MOI 60 GIAY
            -- "Kho con" truoc day chi doi khi bam DANG NHAP / TAI LAI, nen may
            -- A giu 5 acc ma may B van hien so cu -> tuong nhu hai may thay
            -- cung mot con so. Nay tu hoi lai web dinh ky.
            -- Dang CHO XAC NHAN thi bo qua (tranh doi so ngay truoc mat).
            -- =========================================================
            if not _G.Mod_FarmKc_LamMoiLoop and _G.Timer and _G.Timer.StartLoop then
                pcall(function()
                    _G.Mod_FarmKc_LamMoiLoop = _G.Timer.StartLoop(60, -1, function()
                        pcall(function()
                            if _G.Mod_FarmKc_ChoXacNhan then return end
                            if not _G.Mod_FarmKc_NapCongViec then return end
                            _G.Mod_FarmKc_NapCongViec(true)   -- im lang
                        end)
                    end)
                end)
            end

            if not _G.Mod_FarmKc_PanelLoop and _G.Timer and _G.Timer.StartLoop then
                pcall(function()
                    _G.Mod_FarmKc_PanelLoop = _G.Timer.StartLoop(1.0, -1, function()
                        pcall(function()
                            if _G.Mod_FarmKc_CapNhatPanel then
                                _G.Mod_FarmKc_CapNhatPanel()
                            end
                        end)
                    end)
                end)
            end

            -- Moi lan MOD cu bao doi acc / doi trang thai cung cap nhat panel moi
            if _G.Mod_UpdateServerStatusUI and not _G.Mod_FarmKc_DaBocStatusUI then
                _G.Mod_FarmKc_DaBocStatusUI = true
                local goc = _G.Mod_UpdateServerStatusUI
                _G.Mod_UpdateServerStatusUI = function(...)
                    pcall(goc, ...)
                    pcall(CapNhat)
                end
            end

            -- ---------- 7) Chon mot cong viec ----------
            local function VeNutViec()  -- khai bao truoc de ChonViec goi duoc
            end

            local function ChonViec(v, imLang)
                if not v then return end
                local maCu = tostring(_G.Mod_Farm_JobCode or "")
                _G.Mod_FarmKc_Job = v
                _G.Mod_Farm_JobCode      = tostring(v.jobCode or "")
                _G.Mod_Farm_JobRangeFrom = tonumber(v.rangeFrom) or 0
                _G.Mod_Farm_JobRangeTo   = tonumber(v.rangeTo) or 0
                _G.Mod_Farm_JobServerId  = tonumber(v.serverId) or 0
                pcall(function()
                    CS.UnityEngine.PlayerPrefs.SetString("Mod_Farm_JobCode", _G.Mod_Farm_JobCode)
                    CS.UnityEngine.PlayerPrefs.Save()
                end)

                -- Khoa che do theo level cua cong viec (dung lai luong cu)
                pcall(function()
                    if _G.Mod_FarmKc_ApplyInviteMode then
                        _G.Mod_FarmKc_ApplyInviteMode(
                            (tonumber(v.farmLevel) == 200) and "LV200" or "LV50", true)
                    end
                end)

                -- =============================================================
                -- [MOD FEATURE]: FARM KC - DAT LUON SERVER THEO CONG VIEC
                -- Truoc day chon viec KHONG doi server muc tieu -> chon viec
                -- S520 nhung bot van vao server cu dang nho trong PlayerPrefs.
                -- =============================================================
                pcall(function()
                    local sv = tonumber(v.serverId) or 0
                    if sv > 0 then
                        _G.TARGET_SERVER_ID = sv
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_TargetServer", sv)
                        CS.UnityEngine.PlayerPrefs.Save()
                        if _G.Mod_UpdateServerStatusUI then pcall(_G.Mod_UpdateServerStatusUI) end
                    end
                end)
                if _G.FarmKc_Nhat then
                    _G.FarmKc_Nhat(string.format(
                        ">>> [FARM KC] CHON VIEC %s | Server S%s | Che do %s (target Lv%s) <<<",
                        tostring(v.jobCode), tostring(v.serverId),
                        (tonumber(v.farmLevel) == 200) and "LV200 (farm ma moi)" or "LV50 (nhap ma moi)",
                        tostring(v.farmLevel)))
                end

                CapNhat()
                VeNutViec()

                -- =============================================================
                -- [MOD FEATURE]: CHON MAY CHU = CHI XEM, KHONG GIU TAI KHOAN
                -- Truoc day cho nay goi luon NapAccTuWeb -> bam thu may may chu
                -- la DA KHOA tai khoan o tung may chu do, giu cho lung tung.
                -- Nay viec xin + khoa tai khoan CHI xay ra khi bam BAT DAU va
                -- da qua buoc XAC NHAN.
                -- =============================================================
                -- CHI xoa danh sach khi THAT SU doi sang may chu khac va bot
                -- KHONG chay. Lam moi dinh ky cung goi vao day - xoa nham la
                -- mat danh sach acc dang cay giua chung phien.
                pcall(function()
                    if _G.Bot_Running then return end
                    if maCu ~= "" and maCu == tostring(v.jobCode or "") then return end
                    _G.Mod_FarmKc_WebAccounts = nil
                    _G.Mod_FarmKc_SoAccPhien = 0
                    _G.Mod_FarmKc_PhienDaChay = 0
                end)

                if (not imLang) and _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg("ĐÃ CHỌN MÁY CHỦ: " .. tostring(v.jobCode))
                end
            end
            _G.Mod_FarmKc_ChonViec = ChonViec

            -- =================================================================
            -- [MOD FEATURE]: FARM KC - BAM CHON / BO CHON MOT VIEC (TOGGLE)
            -- Bam lan dau  -> them vao cuoi hang doi, khoa viec tren web ngay
            -- Bam lan nua  -> bo khoi hang doi
            -- Viec dau hang doi la viec dang chay.
            -- =================================================================
            local function TimViecTheoMa(ma)
                for _, v in ipairs(_G.Mod_FarmKc_DsViec) do
                    if tostring(v.jobCode) == tostring(ma) then return v end
                end
                return nil
            end
            _G.Mod_FarmKc_TimViecTheoMa = TimViecTheoMa

            local function KhoaHangDoi()
                if #hangDoi == 0 then return end
                if not _G.FarmKc_Api_JobClaim then return end
                local banSao = {}
                for k, v in ipairs(hangDoi) do banSao[k] = v end
                _G.FarmKc_Api_JobClaim(banSao, function(ok, obj, err)
                    if not ok then
                        pcall(function()
                            lblTacVu.text = "Tác vụ: Lỗi khoá việc - " .. tostring(err or "")
                        end)
                        return
                    end
                    -- Viec nao bi tu choi thi nha khoi hang doi, bao ro ly do
                    local tuChoi = obj and obj.tuChoi
                    if tuChoi and #tuChoi > 0 then
                        for _, tc in ipairs(tuChoi) do
                            local vt = ViTriTrongHangDoi(tc.jobCode)
                            if vt then table.remove(hangDoi, vt) end
                            if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                                _G.FloatingWordUtility.QuickMsg(string.format(
                                    "KHÔNG NHẬN ĐƯỢC %s: %s %s",
                                    tostring(tc.jobCode), tostring(tc.lyDo or ""),
                                    tostring(tc.deviceName or "")))
                            end
                        end
                    end
                    pcall(function()
                        lblTacVu.text = string.format("Tác vụ: Đã khoá %d việc cho máy này",
                            tonumber(obj and obj.soKhoaDuoc) or 0)
                    end)
                    VeNutViec()
                end)
            end
            _G.Mod_FarmKc_KhoaHangDoi = KhoaHangDoi

            -- =================================================================
            -- [MOD FEATURE]: MOI GIA LAP CHI CHAY MOT PHIEN TAI MOT THOI DIEM
            -- Bo han hang doi nhieu viec: bam the nao thi CHON the do, the cu
            -- tu bo chon. Mot gia lap khong the vua cay Lv50 vua cay Lv200,
            -- cung khong the cay 2 may chu cung luc.
            -- Dang chay thi khong cho doi phien - phai bam KET THUC truoc.
            -- =================================================================
            local function DoiChonViec(v)
                if not v then return end
                local ma = tostring(v.jobCode)

                if _G.Bot_Running then
                    if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                        _G.FloatingWordUtility.QuickMsg("ĐANG CHẠY - BẤM KẾT THÚC TRƯỚC KHI ĐỔI PHIÊN!")
                    end
                    return
                end

                -- Bam lai dung the dang chon -> bo chon
                if _G.Mod_FarmKc_Job and tostring(_G.Mod_FarmKc_Job.jobCode) == ma then
                    _G.Mod_FarmKc_Job = nil
                    _G.Mod_Farm_JobCode = ""
                    _G.Mod_FarmKc_WebAccounts = nil
                    for k = #hangDoi, 1, -1 do table.remove(hangDoi, k) end
                    if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                        _G.FloatingWordUtility.QuickMsg("ĐÃ BỎ CHỌN PHIÊN CÀY")
                    end
                    VeNutViec()
                    CapNhat()
                    return
                end

                -- Doi may chu thi huy xac nhan dang cho (tranh xac nhan nham)
                if _G.Mod_FarmKc_ChoXacNhan then
                    _G.Mod_FarmKc_ChoXacNhan = false
                    if _G.Mod_FarmKc_CapNhatNutChay then pcall(_G.Mod_FarmKc_CapNhatNutChay) end
                end

                -- Chon the moi -> thay the hoan toan cai cu
                for k = #hangDoi, 1, -1 do table.remove(hangDoi, k) end
                table.insert(hangDoi, ma)
                ChonViec(v)
                VeNutViec()
                CapNhat()
            end
            _G.Mod_FarmKc_DoiChonViec = DoiChonViec

            -- =================================================================
            -- [MOD FEATURE]: FARM KC - XONG MOT VIEC -> SANG VIEC KE TIEP
            -- Goi tu luong farm khi het acc cua viec hien tai.
            -- Tra ve true neu da chuyen sang viec moi, false neu het hang doi.
            -- =================================================================
            -- =================================================================
            -- [MOD FEATURE]: XONG PHIEN -> GIU NGUYEN LUA CHON MAY CHU
            -- Truoc day chay het phien la xoa luon `Mod_FarmKc_Job` -> moi dong
            -- thong tin ben duoi trong tron, the may chu van sang xanh nhung
            -- panel lai bao "chua chon". Nay chi dung bot, GIU may chu da chon
            -- de khach bam BAT DAU chay tiep ma khong phai chon lai.
            -- =================================================================
            _G.Mod_FarmKc_ViecKeTiep = function()
                if #hangDoi == 0 then return false end
                local maXong = hangDoi[1]
                pcall(function()
                    if _G.FarmKc_Api_JobHeartbeat then
                        _G.FarmKc_Api_JobHeartbeat(maXong,
                            tonumber(_G.Mod_Farm_JobRangeTo) or 0, "DONE", nil)
                    end
                end)

                -- =========================================================
                -- [MOD FEATURE]: XONG PHIEN -> DANH DAU HOAN THANH, NHA LEASE,
                -- TRA NUT VE "BAT DAU"
                -- Truoc day chi goi CapNhat (chi ve lai chu), con nut van la
                -- "KET THUC" mau do du bot da dung -> nhin tuong con dang chay.
                -- =========================================================
                _G.Mod_FarmKc_PhienXong = true
                _G.Mod_FarmKc_PhienXongLuc = os.time()
                _G.Mod_FarmKc_PhienXongSo = tonumber(_G.Mod_FarmKc_SoAccPhien) or 0

                -- Nha lease ngay: acc da cay xong thi tra ve kho cho may khac
                pcall(function()
                    if _G.FarmKc_Api_LeaseKeep and (tonumber(_G.Mod_FarmKc_LeaseServer) or 0) > 0 then
                        _G.FarmKc_Api_LeaseKeep(_G.Mod_FarmKc_LeaseMode,
                            _G.Mod_FarmKc_LeaseServer, true, nil)
                    end
                end)

                if _G.FarmKc_Nhat then
                    _G.FarmKc_Nhat(string.format(
                        ">>> [FARM KC] XONG PHIEN %s (%d tai khoan) - da nha lease <<<",
                        tostring(maXong), _G.Mod_FarmKc_PhienXongSo))
                end

                -- Tra nut ve "BAT DAU" (cho Bot_Running kip ve false)
                pcall(function()
                    if not (_G.Timer and _G.Timer.StartLoop) then return end
                    local n, t = 0, nil
                    t = _G.Timer.StartLoop(1.0, 5, function()
                        n = n + 1
                        if n >= 2 then
                            if t and t.Stop then pcall(function() t:Stop() end) end
                            if _G.Mod_FarmKc_CapNhatNutChay then
                                pcall(_G.Mod_FarmKc_CapNhatNutChay)
                            end
                        end
                    end)
                end)

                CapNhat()
                return false
            end

            _G.Mod_FarmKc_ViecKeTiep_Cu = function()
                local maXong = hangDoi[1]
                local vXong = TimViecTheoMa(maXong)
                if vXong then vXong.hoanThanh = true; vXong.status = "DONE" end
                table.remove(hangDoi, 1)

                if #hangDoi == 0 then
                    _G.Mod_Farm_JobCode = ""
                    VeNutViec()
                    CapNhat()
                    return false
                end

                local ke = TimViecTheoMa(hangDoi[1])
                if not ke then
                    table.remove(hangDoi, 1)
                    return _G.Mod_FarmKc_ViecKeTiep()
                end
                if _G.FarmKc_Nhat then
                    _G.FarmKc_Nhat(string.format(">>> [FARM KC] XONG %s -> SANG VIEC KE TIEP: %s <<<",
                        tostring(maXong), tostring(ke.jobCode)))
                end
                _G.Mod_FarmKc_PhienDaChay = 0
                _G.CurrentAccountIndex = 1
                ChonViec(ke, true)
                VeNutViec()
                CapNhat()
                return true
            end


            -- ---------- 8) Ve luoi nut server (moi nut = mot cong viec) ----------
            VeNutViec = function()
                DonNutViec()
                local SO_COT, SO_HANG = 4, 2
                local RONG, CAO, CACH = 208, 30, 8
                local TOI_DA = SO_COT * SO_HANG
                pcall(function()
                    if #_G.Mod_FarmKc_DsViec > TOI_DA then
                        lblTongJob.text = string.format("%d máy chủ (hiện %d)", #_G.Mod_FarmKc_DsViec, TOI_DA)
                    else
                        lblTongJob.text = string.format("%d máy chủ khả dụng", #_G.Mod_FarmKc_DsViec)
                    end
                end)
                for i, v in ipairs(_G.Mod_FarmKc_DsViec) do
                    if i > TOI_DA then break end
                    local cot = (i - 1) % SO_COT
                    local hang = math.floor((i - 1) / SO_COT)
                    local x = 12 + cot * (RONG + CACH)
                    local y = 276 - hang * (CAO + 6)

                    -- =====================================================
                    -- [MOD FEATURE]: MOI GIA LAP MOT PHIEN -> bo so thu tu hang doi
                    --   xong         -> xam, bam khong an
                    --   may khac giu -> do, bam khong an
                    --   dang chon    -> xanh la (chi mot the duy nhat)
                    -- =====================================================
                    local xong = (v.hoanThanh == true) or (tostring(v.status or "") == "DONE")
                    local dangChay = _G.Mod_FarmKc_Job and (_G.Mod_FarmKc_Job.jobCode == v.jobCode)
                    local conLaiThe = tonumber(v.conLai)
                        or math.max(0, (tonumber(v.tongAcc) or 0) - (tonumber(v.daXong) or 0))

                    local nhan
                    if xong then
                        nhan = string.format("✓ S%s · Lv%s  (đã xong)",
                            tostring(v.serverId), tostring(v.farmLevel))
                    else
                        nhan = string.format("%sS%s · Lv%s  (còn %d acc)",
                            dangChay and "▶ " or "",
                            tostring(v.serverId), tostring(v.farmLevel), conLaiThe)
                    end

                    local mauNen = Color(0.16, 0.18, 0.23, 1)
                    local mauChu = Color.white
                    if xong then
                        mauNen = Color(0.13, 0.14, 0.16, 1)      -- xam chim
                        mauChu = Color(0.40, 0.44, 0.50, 1)
                    -- [MOD FEATURE]: KHONG con to do ca may chu. Khoa nam o
                    -- muc TAI KHOAN nen nhieu may van cung cay mot may chu.
                    elseif dangChay then
                        mauNen = Color(0.16, 0.52, 0.28, 1)      -- xanh la: phien dang chon
                    end

                    local go = Nut("FkcBtnJob" .. i, x, y, RONG, CAO, nhan,
                        mauNen, mauChu, 11, function()
                            if xong then
                                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                                    _G.FloatingWordUtility.QuickMsg("VIỆC NÀY ĐÃ HOÀN THÀNH")
                                end
                                return
                            end
                            if _G.Mod_FarmKc_DoiChonViec then _G.Mod_FarmKc_DoiChonViec(v) end
                        end)
                    table.insert(nutViec, go)
                end

                if #_G.Mod_FarmKc_DsViec == 0 then
                    for i = 1, SO_COT do
                        local go = Nut("FkcBtnJobEmpty" .. i, 12 + (i - 1) * (RONG + CACH), 276, RONG, CAO,
                            string.format("[ Chưa tải Job #%d ]", i),
                            Color(0.13, 0.14, 0.17, 1), Color(0.40, 0.44, 0.50, 1), 11, nil)
                        table.insert(nutViec, go)
                    end
                end
            end
            VeNutViec()

            -- ---------- 9) Nut KIEM TRA DANG NHAP ----------
            local function NapCongViec(imLang)
                local u, m = "", ""
                pcall(function() u = tostring(inTk.text or "") end)
                pcall(function() m = tostring(inMk.text or "") end)
                u = (string.gsub(u, "^%s*(.-)%s*$", "%1"))
                m = (string.gsub(m, "^%s*(.-)%s*$", "%1"))

                if u == "" or m == "" then
                    pcall(function()
                        lblTrangThaiDN.text = "• Thiếu TK/MK"
                        lblTrangThaiDN.color = Color(1, 0.45, 0.4, 1)
                    end)
                    return
                end

                pcall(function()
                    CS.UnityEngine.PlayerPrefs.SetString("Mod_Farm_WebUsername", u)
                    CS.UnityEngine.PlayerPrefs.SetString("Mod_Farm_WebPassword", m)
                    CS.UnityEngine.PlayerPrefs.Save()
                    lblTrangThaiDN.text = "• Đang kiểm tra..."
                    lblTrangThaiDN.color = Color(1, 0.85, 0.4, 1)
                    lblTacVu.text = "Tác vụ: Đang tải danh sách máy chủ..."
                end)

                _G.FarmKc_Api_GetJobs(u, m, function(ok, obj, err)
                    if not ok or not obj then
                        pcall(function()
                            lblTrangThaiDN.text = "• Lỗi đăng nhập"
                            lblTrangThaiDN.color = Color(1, 0.45, 0.4, 1)
                            lblTacVu.text = "Tác vụ: " .. tostring(err or "không gọi được web")
                        end)
                        return
                    end

                    _G.Mod_FarmKc_DsViec = obj.jobs or {}
                    pcall(function()
                        lblTrangThaiDN.text = "• Đã đăng nhập"
                        lblTrangThaiDN.color = Color(0.45, 0.95, 0.5, 1)
                        if #_G.Mod_FarmKc_DsViec == 0 then
                            lblTacVu.text = "Tác vụ: Chưa có máy chủ nào khả dụng"
                        else
                            lblTacVu.text = string.format("Tác vụ: Có %d máy chủ để cày", #_G.Mod_FarmKc_DsViec)
                        end
                    end)

                    -- Khong co viec -> bo danh sach acc dang giu, tranh chay nham
                    if #_G.Mod_FarmKc_DsViec == 0 then
                        _G.Mod_FarmKc_Job = nil
                        _G.Mod_Farm_JobCode = ""
                        _G.Mod_FarmKc_WebAccounts = nil
                    end

                    -- Uu tien viec da chon lan truoc
                    local maCu = ""
                    pcall(function()
                        maCu = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_JobCode", "")
                    end)
                    local chon = nil
                    for _, v in ipairs(_G.Mod_FarmKc_DsViec) do
                        if maCu ~= "" and tostring(v.jobCode) == maCu and not v.dangChayOMayKhac then
                            chon = v
                        end
                    end
                    if (not chon) and #_G.Mod_FarmKc_DsViec == 1 and not _G.Mod_FarmKc_DsViec[1].dangChayOMayKhac then
                        chon = _G.Mod_FarmKc_DsViec[1]
                    end

                    VeNutViec()
                    if chon then ChonViec(chon, true) else CapNhat() end
                end)
            end
            _G.Mod_FarmKc_NapCongViec = NapCongViec

            Nut("FkcBtnLogin", 582, 358, 160, 30, "ĐĂNG NHẬP",
                Color(0.13, 0.45, 0.80, 1), Color.white, 12,
                function() NapCongViec(false) end)

            -- ---------- 10) Nut RESET DAI GOC ----------
            Nut("FkcBtnReset", 764, 310, 92, 26, "⟳ TẢI LẠI",
                Color(0.35, 0.22, 0.60, 1), Color.white, 12, function()
                    if not _G.Mod_FarmKc_Job then
                        if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                            _G.FloatingWordUtility.QuickMsg("CHƯA CHỌN MÁY CHỦ!")
                        end
                        return
                    end
                    _G.CurrentAccountIndex = 1
                    pcall(function()
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_CurAccIndex", 1)
                        CS.UnityEngine.PlayerPrefs.Save()
                    end)
                    pcall(function() lblTacVu.text = "Tác vụ: Đang tải lại danh sách..." end)
                    if _G.Mod_FarmKc_NapAccTuWeb then
                        _G.Mod_FarmKc_NapAccTuWeb(function(ok, soAcc, loi)
                            pcall(function()
                                if ok then
                                    local khoCon = soAcc or 0
                                    local soDat = tonumber(_G.Mod_FarmKc_SoLuong) or 0
                                    if soDat <= 0 or soDat > khoCon then soDat = khoCon end
                                    lblTacVu.text = string.format(
                                        "Tác vụ: Đã tải lại — còn %d tài khoản chưa cày · phiên này cày %d",
                                        khoCon, soDat)
                                else
                                    lblTacVu.text = "Tác vụ: Lỗi - " .. tostring(loi or "")
                                end
                            end)
                            CapNhat()
                        end)
                    end
                end)

            -- =================================================================
            -- [MOD FEATURE]: HAI HANG NUT CAI DAT O DAY PANEL (y = 18 va 72)
            -- Hang tren : 3 nut chinh so  [-] Lv Bo NH [+] | % Vuot Thu | Delay NH
            -- Hang duoi : 2 nut gat       AUTO HL | AUTO QTQ  (dan deu)
            -- Dung boQuaDY = true -> toa do that o day panel, khong cong DY.
            -- Cac nut nay dieu khien DUNG bien toan cuc cua ban cu, nen logic
            -- farm khong phai sua gi.
            -- =================================================================
            local Y_HANG_SO  = 124   -- 3 cum chinh so (tren cung cua day)
            local Y_HANG_GAT = 72    -- 2 nut gat AUTO
            local Y_HANG_CHINH = 14  -- nut BAT DAU - hanh dong chinh, duoi cung

            -- ----- Mot cum chinh so: [-] <nhan> [+] -----
            local function CumChinhSo(ten, x, w, nhan, layGiaTri, datGiaTri, buoc)
                local CAO, WB = 44, 40
                local txtNhan
                Khung(ten .. "Nen", x, Y_HANG_SO, w, CAO, Color(0.13, 0.15, 0.19, 1), true)
                Nut(ten .. "Tru", x, Y_HANG_SO, WB, CAO, "−",
                    Color(0.22, 0.24, 0.30, 1), Color.white, 20, function()
                        datGiaTri((layGiaTri() or 0) - (buoc or 1))
                        pcall(function() txtNhan.text = nhan() end)
                    end, true)
                txtNhan = Chu(ten .. "Chu", x + WB, Y_HANG_SO, w - WB * 2, CAO,
                    nhan(), 14, Color(0.55, 0.92, 1.0, 1), TextAnchor.MiddleCenter, true)
                Nut(ten .. "Cong", x + w - WB, Y_HANG_SO, WB, CAO, "+",
                    Color(0.22, 0.24, 0.30, 1), Color.white, 20, function()
                        datGiaTri((layGiaTri() or 0) + (buoc or 1))
                        pcall(function() txtNhan.text = nhan() end)
                    end, true)
                return txtNhan
            end

            -- 1. Lv Bo NH
            CumChinhSo("FkcLvNH", 12, 282,
                function() return "Lv Bỏ NH: " .. tostring(_G.Mod_StopQueenLevel or 145) end,
                function() return tonumber(_G.Mod_StopQueenLevel) or 145 end,
                function(v)
                    _G.Mod_StopQueenLevel = math.max(1, math.min(400, tonumber(v) or 145))
                    pcall(function()
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_StopQueenLevel", _G.Mod_StopQueenLevel)
                        CS.UnityEngine.PlayerPrefs.Save()
                    end)
                end)

            -- 2. % Vuot Thu
            CumChinhSo("FkcVuotThu", 298, 282,
                function() return "% Vượt Thủ: " .. tostring(_G.Mod_OverDefPct or 10) .. "%" end,
                function() return tonumber(_G.Mod_OverDefPct) or 10 end,
                function(v)
                    _G.Mod_OverDefPct = math.max(0, math.min(100, tonumber(v) or 10))
                    pcall(function()
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_OverDefPct", _G.Mod_OverDefPct)
                        CS.UnityEngine.PlayerPrefs.Save()
                    end)
                end)

            -- 3. Delay Nu Hoang
            CumChinhSo("FkcDelayNH", 584, 282,
                function() return "Delay Nữ Hoàng: " .. tostring(_G.Mod_QueenDelaySec or 20) .. "s" end,
                function() return tonumber(_G.Mod_QueenDelaySec) or 20 end,
                function(v)
                    _G.Mod_QueenDelaySec = math.max(1, math.min(300, tonumber(v) or 20))
                    pcall(function()
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_QueenDelaySec_v2", _G.Mod_QueenDelaySec)
                        CS.UnityEngine.PlayerPrefs.Save()
                    end)
                end)

            -- ----- Hang 2 nut gat, dan deu -----
            local function NhanGat(bat, ten)
                return ten .. ": " .. (bat and "BẬT" or "TẮT")
            end
            local goHL, imgHL, txtHL
            local goQTQ, imgQTQ, txtQTQ

            local function VeLaiNutGat()
                pcall(function()
                    if txtHL and not txtHL:Equals(nil) then
                        txtHL.text = NhanGat(_G.Mod_AutoBCActive, "AUTO HL")
                        imgHL.color = _G.Mod_AutoBCActive
                            and Color(0.15, 0.65, 0.30, 1) or Color(0.22, 0.24, 0.30, 1)
                    end
                    if txtQTQ and not txtQTQ:Equals(nil) then
                        txtQTQ.text = NhanGat(_G.Mod_AutoDSActive, "AUTO QTQ")
                        imgQTQ.color = _G.Mod_AutoDSActive
                            and Color(0.15, 0.65, 0.30, 1) or Color(0.22, 0.24, 0.30, 1)
                    end
                end)
            end

            goHL, imgHL, txtHL = Nut("FkcBtnAutoHL", 12, Y_HANG_GAT, 426, 44,
                NhanGat(_G.Mod_AutoBCActive, "AUTO HL"),
                Color(0.22, 0.24, 0.30, 1), Color.white, 15, function()
                    _G.Mod_AutoBCActive = not _G.Mod_AutoBCActive
                    _G.Mod_AutoBCDSActive = (_G.Mod_AutoBCActive or _G.Mod_AutoDSActive)
                    pcall(function()
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_AutoBC", _G.Mod_AutoBCActive and 1 or 0)
                        CS.UnityEngine.PlayerPrefs.Save()
                    end)
                    if _G.UpdateAutoBCBtnUI then pcall(_G.UpdateAutoBCBtnUI) end
                    VeLaiNutGat()
                    if _G.Mod_AutoBCActive and _G.Bot_Running and not _G.Mod_IsRunningInstance
                       and _G.CheckAndRunBloodCastleOrDemonPlaza then
                        pcall(_G.CheckAndRunBloodCastleOrDemonPlaza)
                    end
                end, true)

            goQTQ, imgQTQ, txtQTQ = Nut("FkcBtnAutoQTQ", 442, Y_HANG_GAT, 426, 44,
                NhanGat(_G.Mod_AutoDSActive, "AUTO QTQ"),
                Color(0.22, 0.24, 0.30, 1), Color.white, 15, function()
                    _G.Mod_AutoDSActive = not _G.Mod_AutoDSActive
                    _G.Mod_AutoBCDSActive = (_G.Mod_AutoBCActive or _G.Mod_AutoDSActive)
                    pcall(function()
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_AutoDS", _G.Mod_AutoDSActive and 1 or 0)
                        CS.UnityEngine.PlayerPrefs.Save()
                    end)
                    if _G.UpdateAutoDSBtnUI then pcall(_G.UpdateAutoDSBtnUI) end
                    VeLaiNutGat()
                    if _G.Mod_AutoDSActive and _G.Bot_Running and not _G.Mod_IsRunningInstance
                       and _G.CheckAndRunBloodCastleOrDemonPlaza then
                        pcall(_G.CheckAndRunBloodCastleOrDemonPlaza)
                    end
                end, true)

            VeLaiNutGat()
            _G.Mod_FarmKc_VeLaiNutGat = VeLaiNutGat

            -- ---------- 11) Hang nut chinh ----------
            -- [MOD FEATURE]: GOP BAT DAU + TAM DUNG THANH MOT NUT
            -- Dang chay -> hien "KET THUC" (do). Dang dung -> hien "BAT DAU" (xanh).
            -- Nut KICH THUOC day ra sat vien phai vi khong phai hanh dong chinh.
            local goBatDau, imgBatDau, txtBatDau = Nut("FkcBtnStart", 12, Y_HANG_CHINH, 856, 52,
                "▶ BẮT ĐẦU", Color(0.14, 0.62, 0.30, 1), Color.white, 18, nil, true)
            -- =========================================================
            -- [MOD FEATURE]: NUT KICH THUOC (thay nut THU GON + nut ZOOM doc)
            -- Mo ta: Moi lan bam chuyen co menu 1.0x -> 1.2x -> 1.5x -> 1.0x.
            --        Dung lai dung logic zoom cu (Mod_MenuScale + PlayerPrefs
            --        + UpdateZoomVisuals) nen co da chon duoc nho cho lan sau.
            -- =========================================================
            local function NhanKichThuoc()
                local cur = tonumber(_G.Mod_MenuScale) or 1.0
                return string.format("%.1fx", cur)
            end
            -- [MOD FEATURE]: NUT CO LA MOT DAI DOC DAN VAO VIEN PHAI
            -- Cao bang tron cum 3 hang nut o day: tu mep DUOI nut BAT DAU
            -- (Y_HANG_CHINH) len mep TREN hang chinh so (Y_HANG_SO + 44).
            -- Nho han ra ngoai mep phai nen khong chiem cho ben trong panel.
            local CO_Y = Y_HANG_CHINH
            local CO_CAO = (Y_HANG_SO + 44) - Y_HANG_CHINH
            local _, _, txtKichThuoc = Nut("FkcBtnSize", 880, CO_Y, 46, CO_CAO, NhanKichThuoc(),
                Color(0.16, 0.18, 0.22, 1), Color(0.62, 0.68, 0.76, 1), 12, nil, true)
            pcall(function()
                local goSize = panelGo.transform:Find("FkcBtnSize").gameObject
                goSize:GetComponent(typeof(Button)).onClick:AddListener(function()
                    local cur = tonumber(_G.Mod_MenuScale) or 1.0
                    local tiep = 1.0
                    if math.abs(cur - 1.0) < 0.05 then
                        tiep = 1.2
                    elseif math.abs(cur - 1.2) < 0.05 then
                        tiep = 1.5
                    else
                        tiep = 1.0
                    end
                    _G.Mod_MenuScale = tiep
                    pcall(function()
                        CS.UnityEngine.PlayerPrefs.SetFloat("Mod_MenuScale", tiep)
                        CS.UnityEngine.PlayerPrefs.Save()
                    end)
                    pcall(UpdateZoomVisuals)
                    pcall(function() txtKichThuoc.text = NhanKichThuoc() end)
                end)
            end)

            -- [MOD FEATURE]: MOT NUT DOI VAI - dang chay thi thanh KET THUC
            local function CapNhatNutChay()
                pcall(function()
                    -- [MOD FEATURE]: dang cho xac nhan thi giu nguyen nhan cam
                    if _G.Mod_FarmKc_ChoXacNhan then return end
                    if _G.Bot_Running then
                        imgBatDau.color = Color(0.72, 0.18, 0.20, 1)
                        txtBatDau.color = Color.white
                        txtBatDau.text = "■ KẾT THÚC"
                    else
                        imgBatDau.color = Color(0.14, 0.62, 0.30, 1)
                        txtBatDau.color = Color.white
                        txtBatDau.text = "▶ BẮT ĐẦU"
                    end
                end)
                CapNhat()
            end
            _G.Mod_FarmKc_CapNhatNutChay = CapNhatNutChay

            pcall(function()
                -- [MOD FEATURE]: MOT NUT LAM CA HAI VIEC
                -- Dang dung -> bam de BAT DAU. Dang chay -> bam de KET THUC.
                goBatDau:GetComponent(typeof(Button)).onClick:AddListener(function()
                    if _G.Bot_Running then
                        -- ----- KET THUC -----
                        -- [MOD FEATURE]: nha ngay cac acc dang giu, khong bat
                        -- may khac cho het 15 phut lease.
                        pcall(function()
                            if _G.FarmKc_Api_LeaseKeep and (tonumber(_G.Mod_FarmKc_LeaseServer) or 0) > 0 then
                                _G.FarmKc_Api_LeaseKeep(_G.Mod_FarmKc_LeaseMode,
                                    _G.Mod_FarmKc_LeaseServer, true, nil)
                            end
                        end)
                        if _G.ToggleAutoFarmBot then _G.ToggleAutoFarmBot()
                        elseif _G.StopAutoFarmBot then _G.StopAutoFarmBot() end
                        if _G.ModUpdatePanelBotBtn then pcall(_G.ModUpdatePanelBotBtn) end
                        pcall(function()
                            lblTacVu.text = "Tác vụ: Đã kết thúc"
                            if _G.Mod_Farm_JobCode and _G.Mod_FarmKc_BaoNhipTim then
                                _G.Mod_FarmKc_BaoNhipTim(_G.CurrentAccountIndex or 0, "PAUSED")
                            end
                        end)
                        CapNhatNutChay()
                        return
                    end

                    -- =====================================================
                    -- [MOD FEATURE]: BUOC XAC NHAN TRUOC KHI NHAN TAI KHOAN
                    -- Nhan tai khoan la KHOA chung lai 15 phut, may khac khong
                    -- dung duoc. Bam nham mot cai la giu mat ca lo. Nay phai
                    -- bam HAI LAN: lan dau nut doi thanh "XAC NHAN: cay N acc?"
                    -- (mau cam, cho 6 giay), bam lan nua moi thuc su nhan.
                    -- Khong bam trong 6 giay thi tu huy, khong giu gi het.
                    -- =====================================================
                    if not _G.Mod_FarmKc_ChoXacNhan then
                        if not _G.Mod_FarmKc_Job then
                            if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                                _G.FloatingWordUtility.QuickMsg("CHƯA CHỌN MÁY CHỦ - BẤM ĐĂNG NHẬP RỒI CHỌN MÁY CHỦ!")
                            end
                            return
                        end
                        local soDat = tonumber(_G.Mod_FarmKc_SoLuong) or 0
                        if soDat <= 0 then soDat = tonumber(_G.Mod_FarmKc_KhoConLai) or 0 end
                        if soDat <= 0 then
                            if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                                _G.FloatingWordUtility.QuickMsg("MÁY CHỦ NÀY KHÔNG CÒN TÀI KHOẢN NÀO")
                            end
                            return
                        end

                        _G.Mod_FarmKc_ChoXacNhan = true
                        pcall(function()
                            imgBatDau.color = Color(0.85, 0.50, 0.12, 1)
                            txtBatDau.text = string.format(
                                "XÁC NHẬN: nhận %d tài khoản S%s?  (bấm lại)",
                                soDat, tostring(_G.Mod_FarmKc_Job.serverId or "--"))
                            lblTacVu.text = string.format(
                                "Tác vụ: Sẽ giữ %d tài khoản cho máy này trong 15 phút — bấm lại để xác nhận",
                                soDat)
                        end)
                        -- Tu huy sau 6 giay neu khong bam tiep
                        pcall(function()
                            if not (_G.Timer and _G.Timer.StartLoop) then return end
                            local n, t = 0, nil
                            t = _G.Timer.StartLoop(1.0, 8, function()
                                n = n + 1
                                if not _G.Mod_FarmKc_ChoXacNhan then
                                    if t and t.Stop then pcall(function() t:Stop() end) end
                                    return
                                end
                                if n >= 6 then
                                    if t and t.Stop then pcall(function() t:Stop() end) end
                                    _G.Mod_FarmKc_ChoXacNhan = false
                                    pcall(function()
                                        if _G.Mod_FarmKc_CapNhatNutChay then
                                            _G.Mod_FarmKc_CapNhatNutChay()
                                        end
                                        lblTacVu.text = "Tác vụ: Đã huỷ xác nhận"
                                    end)
                                end
                            end)
                        end)
                        return
                    end

                    -- Da xac nhan -> tien hanh nhan tai khoan that
                    _G.Mod_FarmKc_ChoXacNhan = false

                    -- ----- BAT DAU -----
                    if not _G.Mod_FarmKc_Job then
                        if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                            _G.FloatingWordUtility.QuickMsg("CHƯA CHỌN MÁY CHỦ - BẤM ĐĂNG NHẬP RỒI CHỌN MÁY CHỦ!")
                        end
                        return
                    end
                    -- [MOD FEATURE]: KHONG khoa ca may chu nua. Viec giu cho
                    -- nam o buoc xin tai khoan ben duoi (lease tung acc), nen
                    -- may khac van cay duoc nhung acc con lai cung may chu.

                    -- =====================================================
                    -- [MOD FEATURE]: NAP LAI DANH SACH THEO SO LUONG HIEN TAI
                    -- Khach co the doi so luong SAU khi chon may chu. Khong nap
                    -- lai thi bot van chay danh sach cu -> chay nhieu hon so da
                    -- dat ("chay lung tung"). Nap xong moi thuc su chay.
                    -- =====================================================
                    pcall(function()
                        lblTacVu.text = "Tác vụ: Đang lấy danh sách tài khoản..."
                    end)
                    local function ChayThat()
                        if _G.ToggleAutoFarmBot then _G.ToggleAutoFarmBot()
                        elseif _G.StartAutoFarmBot then _G.StartAutoFarmBot() end
                        if _G.ModUpdatePanelBotBtn then pcall(_G.ModUpdatePanelBotBtn) end
                        pcall(function()
                            lblTacVu.text = string.format("Tác vụ: Đang chạy %d tài khoản",
                                tonumber(_G.Mod_FarmKc_SoAccPhien) or 0)
                        end)
                        CapNhatNutChay()
                    end

                    if _G.Mod_FarmKc_NapAccTuWeb then
                        local soXin = tonumber(_G.Mod_FarmKc_SoLuong) or 0
                        _G.Mod_FarmKc_NapAccTuWeb(function(ok, soAcc, loi)
                            if not ok then
                                pcall(function()
                                    lblTacVu.text = "Tác vụ: Lỗi lấy tài khoản - " .. tostring(loi or "")
                                end)
                                return
                            end

                            -- =============================================
                            -- [MOD FEATURE]: MAY KHAC VUA LAY MAT
                            -- Hai may cung chon mot may chu, may kia bam BAT DAU
                            -- truoc va da giu mat acc -> may nay nhan duoc it hon
                            -- so da xin, thanh chi nhan duoc 0.
                            -- Nhan 0 thi TUYET DOI khong chay (se chay nham danh
                            -- sach acc cu con trong bo nho).
                            -- =============================================
                            soAcc = tonumber(soAcc) or 0
                            if soAcc <= 0 then
                                pcall(function()
                                    lblTacVu.text = "Tác vụ: Không nhận được tài khoản nào — máy khác vừa lấy hết. Bấm ⟳ TẢI LẠI."
                                end)
                                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                                    _G.FloatingWordUtility.QuickMsg("KHÔNG CÒN TÀI KHOẢN TRỐNG - MÁY KHÁC VỪA LẤY HẾT!")
                                end
                                if _G.Mod_FarmKc_CapNhatPanel then pcall(_G.Mod_FarmKc_CapNhatPanel) end
                                return
                            end
                            if soXin > 0 and soAcc < soXin then
                                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                                    _G.FloatingWordUtility.QuickMsg(string.format(
                                        "CHỈ NHẬN ĐƯỢC %d/%d TÀI KHOẢN (máy khác đang giữ phần còn lại)",
                                        soAcc, soXin))
                                end
                            end
                            ChayThat()
                        end)
                    else
                        ChayThat()
                    end
                end)
            end)

            CapNhatNutChay()

            -- Da luu tai khoan tu lan truoc -> tu nap lai cong viec (im lang)
            if savedUser ~= "" and savedPass ~= "" then
                pcall(function() NapCongViec(true) end)
            end
        end)

        end)
    if not status then
        WriteLog("LỖI TẠO UI: " .. tostring(err))
    end
end


-- =========================================================================
-- [MOD FEATURE]: HÀM LẤY DANH SÁCH SERVER ĐƯỢC CHỌN (SELECTED SERVER LIST)
-- =========================================================================
_G.GetSelectedServerList = function()
    local target = _G.TARGET_SERVER_ID or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)
    return { target }
end

-- =========================================================================
-- [MOD FEATURE]: TẠO MOD UI NGAY TỪ MÀN HÌNH ĐĂNG NHẬP (LOGIN SCENE & IN-GAME)
-- =========================================================================
pcall(function()
    if _G.LoginData then _G.LoginData.isSdk = false end
end)

_G.Mod_CreateUIImmediately = function()
    if not _G.MyModCreated then
        pcall(function()
            _G.MyModCreated = true
            CreateModUI()
        end)
    end
end

-- Tạo ngay khi nạp script
_G.Mod_CreateUIImmediately()

if not _G.ModUIHeartbeat_Started then
    _G.ModUIHeartbeat_Started = true
    if _G.Timer and _G.Timer.StartLoopForever then
        _G.Timer.StartLoopForever(0.5, function()
            if not _G.MyModCreated then
                _G.Mod_CreateUIImmediately()
            end
        end)
    elseif _G.Timer and _G.Timer.StartLoop then
        _G.Timer.StartLoop(0.5, -1, function()
            if not _G.MyModCreated then
                _G.Mod_CreateUIImmediately()
            end
        end)
    end
end

if _G.RoleManager and not _G.Mod_HookedRoleManager_Monster then
    _G.Mod_HookedRoleManager_Monster = true
    -- Removed faulty CreateMonster hook. Boss logic moved to Timer.
end

-- =========================================================================
-- [MOD FEATURE]: BYPASS KIỂM TRA PHỤ BẢN (INSTANCE ENTRY BYPASS)
-- Mô tả: Can thiệp hàm điều hướng vào các phụ bản phó bản.
-- =========================================================================
_G.Mod_BypassInstanceEnter = function(self, control, originalFunc, uiid)
    if not (_G.Mod_IsActive and _G.Mod_IsActive()) then
        if originalFunc then originalFunc(self, control) end
        return
    end
    if _G.Mod_InfiniteInstance then
        if _G.TeamUpQuicklyData then
            _G.TeamUpQuicklyData.SetInstanceUI(self.name)
        end
        if _G.UIManager then _G.UIManager.Hide(uiid) end

        if _G.NetManager and _G.InstanceMatchMessage then
            local mapId = self.ContentData and self.ContentData.mapId or 0
            _G.NetManager.Send(_G.InstanceMatchMessage.ReqInstanceMatchCreateTeam, {
                instanceId = mapId
            })
        end
    else
        if originalFunc then originalFunc(self, control) end
    end
end



local status, err = pcall(function()
    if _G.UIManager and not _G.MyModHooked then
        _G.MyModHooked = true
        -- WriteLog("Hooked UIManager trực tiếp!")

        local original_Show = _G.UIManager.Show
        _G.UIManager.Show = function(name, args, animation)
            local ret = nil
            if original_Show then ret = original_Show(name, args, animation) end

            if name == "Tip_MonsterTipUI" then
                if _G.Mod_StopBossDeathRushAndJiggle then
                    _G.Mod_StopBossDeathRushAndJiggle("UIManager.Show Tip_MonsterTipUI")
                end
            end

            if name == "Main_MainMenuUI" then
                if not _G.MyModCreated then
                    _G.MyModCreated = true
                    CreateModUI()
                end
            end

            return ret
        end
    else
        WriteLog("LỖI: UIManager chưa được tải! ")
    end
end)
if not status then
    WriteLog("LỖI HOOK UIManager: " .. tostring(err))
end


-- ============================================================================
-- CHỨC NĂNG TỰ ĐỘNG MỞ RƯƠNG VÀNG SỐ LẺ, HÚT ĐỒ BATCH LOOT & THU HỒI ĐỒ RÁC
-- Máy Trạng Thái (State Machine Loop 0.1s): 
-- OPEN ➔ WAIT_DROP (chờ 1.0s hút đồ vào túi) ➔ RECYCLE (thu hồi) ➔ WAIT_SYNC (chờ 0.6s sync ô trống) ➔ OPEN
-- ============================================================================
_G.Mod_GoldenChestState = "OPEN"
_G.Mod_GoldenChestWaitTime = 0
_G.Mod_GoldenChestBatchIds = {}

-- PerformVacuumItems và PerformBagRecycle được định nghĩa tại _G.Mod_PerformVacuumItems / _G.Mod_PerformBagRecycle

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG MỞ & PHÂN LOẠI RƯƠNG VÀNG (GOLDEN CHEST AUTOMATION)
-- Mô tả: Tự động mở số lượng lớn Rương Vàng theo đợt và tự nấu trang bị rác.
-- =========================================================================
_G.Mod_ExecuteGoldenChestAutoProcess = function()
    _G.Mod_GoldenChestState = "OPEN"
    _G.Mod_GoldenChestWaitTime = 0
    _G.Mod_GoldenChestBatchIds = {}
end

_G.Mod_StartGoldenChestLoop = function()
    _G.Mod_StartTrackedTimer("GoldenChest", 0.1, -1, function()
        if not (_G.Mod_IsActive and _G.Mod_IsActive()) then return end
        if not _G.Mod_AutoOpenGoldenChest_Enabled then
            _G.Mod_GoldenChestState = "OPEN"
            return
        end

        pcall(function()
            local nowTime = CS.UnityEngine.Time.realtimeSinceStartup

            if _G.Mod_GoldenChestState == "OPEN" then
                local items = _G.BagInfoData and _G.BagInfoData.TotalItems
                if not items and _G.BagInfoData and _G.BagInfoData.GetTotalItems then
                    pcall(function() items = _G.BagInfoData:GetTotalItems() end)
                end
                if not items then return end

                local targetChestId = nil
                local targetChestStackCount = 0
                local totalOddCount = 0

                for k, item in pairs(items) do
                    if item then
                        local tblItem = item.tblItem or (item.data and item.data.tblItem) or {}
                        local name = tblItem.name or item.name or ""
                        local itemCount = item.count or (item.data and item.data.count) or 1
                        local itemType = tblItem.type or 0

                        if itemType == 5 and string.find(name, "Rương Vàng") then
                            local tierNum = tonumber(string.match(name, "%+(%d+)"))
                            if tierNum and (tierNum % 2 ~= 0) then
                                if not targetChestId then
                                    targetChestId = item.id or (item.data and item.data.id)
                                    targetChestStackCount = itemCount
                                end
                                totalOddCount = totalOddCount + itemCount
                            end
                        end
                    end
                end

                if _G.ModUpdateGoldenChestLabel then _G.ModUpdateGoldenChestLabel() end

                if not targetChestId or totalOddCount == 0 or targetChestStackCount == 0 then
                    _G.Mod_AutoOpenGoldenChest_Enabled = false
                    if CS.UnityEngine.PlayerPrefs then
                        CS.UnityEngine.PlayerPrefs.SetInt("Mod_AutoOpenGoldenChest_Enabled", 0)
                        CS.UnityEngine.PlayerPrefs.Save()
                    end
                    if _G.ModUpdateGoldenChestLabel then _G.ModUpdateGoldenChestLabel() end
                    _G.Mod_GoldenChestState = "OPEN"
                    return
                end

                _G.Mod_GoldenChestBatchIds = {}

                -- Mở tối đa 20 rương
                local openCount = math.min(20, targetChestStackCount)
                if openCount > 0 and _G.networkRequest and _G.networkRequest.ReqUseItem then
                    _G.networkRequest.ReqUseItem(openCount, targetChestId)
                end

                -- Chờ 1.0s cho đồ rớt & hút sạch vào túi
                _G.Mod_GoldenChestWaitTime = nowTime + 1.0
                _G.Mod_GoldenChestState = "WAIT_DROP"

            elseif _G.Mod_GoldenChestState == "WAIT_DROP" then
                if _G.Mod_PerformVacuumItems then _G.Mod_PerformVacuumItems() end
                if nowTime >= (_G.Mod_GoldenChestWaitTime or 0) then
                    _G.Mod_GoldenChestState = "RECYCLE"
                end

            elseif _G.Mod_GoldenChestState == "RECYCLE" then
                if _G.Mod_PerformBagRecycle then _G.Mod_PerformBagRecycle() end
                _G.Mod_GoldenChestWaitTime = nowTime + 0.6
                _G.Mod_GoldenChestState = "WAIT_SYNC"

            elseif _G.Mod_GoldenChestState == "WAIT_SYNC" then
                if nowTime >= (_G.Mod_GoldenChestWaitTime or 0) then
                    if _G.ModUpdateGoldenChestLabel then _G.ModUpdateGoldenChestLabel() end
                    _G.Mod_GoldenChestState = "OPEN"
                end
            end
        end)
    end)
end
_G.Mod_StartGoldenChestLoop()


-- =========================================================================
-- [MODULE BOT FARM INTEGRATION - LEVEL 1->200 & MULTI-ACCOUNT]
-- =========================================================================

-- =========================================================================
-- [MOD FEATURE]: THÔNG BÁO CHỮ VÀNG TOP MIDDLE (OVERLAY BẤT CHẤP MỌI SCENE/UI)
-- =========================================================================
_G.Mod_ShowTopNotice = function(msg, duration)
    pcall(function()
        if not msg or msg == "" then return end
        duration = duration or 4.0

        local bannerName = "Mod_TopNoticeBanner"
        local go = CS.UnityEngine.GameObject.Find(bannerName)
        if not go or IsNil(go) then
            go = CS.UnityEngine.GameObject(bannerName)
            CS.UnityEngine.Object.DontDestroyOnLoad(go)

            local canvas = go:AddComponent(typeof(CS.UnityEngine.Canvas))
            canvas.renderMode = CS.UnityEngine.RenderMode.ScreenSpaceOverlay
            canvas.sortingOrder = 32767

            local cs = go:AddComponent(typeof(CS.UnityEngine.UI.CanvasScaler))
            cs.uiScaleMode = CS.UnityEngine.UI.CanvasScaler.ScaleMode.ScaleWithScreenSize
            cs.referenceResolution = CS.UnityEngine.Vector2(1920, 1080)
            cs.matchWidthOrHeight = 0.5

            go:AddComponent(typeof(CS.UnityEngine.UI.GraphicRaycaster))

            -- Panel nền tối mờ
            local bgObj = CS.UnityEngine.GameObject("Bg")
            bgObj.transform:SetParent(go.transform, false)
            local bgRt = bgObj:AddComponent(typeof(CS.UnityEngine.RectTransform))
            bgRt.anchorMin = CS.UnityEngine.Vector2(0.5, 1.0)
            bgRt.anchorMax = CS.UnityEngine.Vector2(0.5, 1.0)
            bgRt.pivot = CS.UnityEngine.Vector2(0.5, 1.0)
            bgRt.anchoredPosition = CS.UnityEngine.Vector2(0, -15)
            bgRt.sizeDelta = CS.UnityEngine.Vector2(1100, 52)

            local bgImg = bgObj:AddComponent(typeof(CS.UnityEngine.UI.Image))
            bgImg.color = CS.UnityEngine.Color(0, 0, 0, 0.72)

            -- Text hiển thị chữ vàng
            local textObj = CS.UnityEngine.GameObject("NoticeText")
            textObj.transform:SetParent(bgObj.transform, false)
            local rt = textObj:AddComponent(typeof(CS.UnityEngine.RectTransform))
            rt.anchorMin = CS.UnityEngine.Vector2(0, 0)
            rt.anchorMax = CS.UnityEngine.Vector2(1, 1)
            rt.pivot = CS.UnityEngine.Vector2(0.5, 0.5)
            rt.sizeDelta = CS.UnityEngine.Vector2(-20, 0)
            rt.anchoredPosition = CS.UnityEngine.Vector2(0, 0)

            local txt = textObj:AddComponent(typeof(CS.UnityEngine.UI.Text))
            local font = CS.UnityEngine.Resources.GetBuiltinResource(typeof(CS.UnityEngine.Font), "Arial.ttf")
            if not font then
                local anyTxt = CS.UnityEngine.Object.FindObjectOfType(typeof(CS.UnityEngine.UI.Text))
                if anyTxt and anyTxt.font then font = anyTxt.font end
            end
            if font then txt.font = font end
            txt.fontSize = 24
            txt.fontStyle = CS.UnityEngine.FontStyle.Normal
            txt.alignment = CS.UnityEngine.TextAnchor.MiddleCenter
            txt.color = CS.UnityEngine.Color(1.0, 0.88, 0.1, 1.0) -- Màu vàng kim rực sáng

            -- Viền đen đậm cho chữ
            local outline = textObj:AddComponent(typeof(CS.UnityEngine.UI.Outline))
            outline.effectColor = CS.UnityEngine.Color(0, 0, 0, 0.95)
            outline.effectDistance = CS.UnityEngine.Vector2(2, -2)
        end

        go:SetActive(true)
        local txtComp = go:GetComponentInChildren(typeof(CS.UnityEngine.UI.Text))
        if txtComp then
            txtComp.text = tostring(msg)
        end

        _G.Mod_TopNoticeSeq = (_G.Mod_TopNoticeSeq or 0) + 1
        local curSeq = _G.Mod_TopNoticeSeq
        Timer.Start(duration, function()
            if _G.Mod_TopNoticeSeq == curSeq and go and not IsNil(go) then
                go:SetActive(false)
            end
        end)
    end)

    -- Đồng thời gọi QuickMsg nếu đang trong game
    pcall(function()
        if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
            _G.FloatingWordUtility.QuickMsg(tostring(msg))
        elseif _G.FloatingTipUtility and _G.FloatingTipUtility.QuickMsg then
            _G.FloatingTipUtility.QuickMsg(tostring(msg))
        end
    end)
end

pcall(function()
    local execTime = os.date("%H:%M:%S")
    if _G.Mod_ShowTopNotice then
        _G.Mod_ShowTopNotice(string.format(">>> [BOT FARM SẴN SÀNG (%s)] MỞ MENU 'VỤT' ĐỂ CẤU HÌNH & CHẠY BOT <<<", execTime), 3.5)
    end
end)

local function TriggerDungeonSkipWait()
    pcall(function()
        local cMap = (_G.SceneData and _G.SceneData.mapId) or 0
        local inBC = (cMap >= 1012000 and cMap <= 1012099)
        local inDS = (cMap >= 1010000 and cMap <= 1010099)
        local inTrans = inBC or inDS or (_G.TranScriptData and _G.TranScriptData.InTranscript)
        if not inTrans then
            return -- Tuyệt đối không gửi gói tin SkipWait nếu không ở trong phó bản
        end

        -- 1. Gửi gói tin mạng SkipWait
        if _G.networkRequest and _G.networkRequest.ReqSkipWait then
            _G.networkRequest.ReqSkipWait()
        end
        if _G.NetManager and _G.MapMessage and _G.MapMessage.ReqSkipWait then
            _G.NetManager.Send(_G.MapMessage.ReqSkipWait)
        end

        -- 2. Tìm Instance_GoalUI
        local goalUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Instance_GoalUI") or (_G.UIID and _G.UIManager.GetUiByName(_G.UIID.Instance_GoalUI)))
        if goalUI then
            if goalUI.btn_rightnowOnClick then
                goalUI:btn_rightnowOnClick(goalUI.btn_rightnow)
            elseif goalUI.btn_rightnow and goalUI.btn_rightnow.OnClick then
                goalUI.btn_rightnow:OnClick()
            end
        end

        -- 3. Tìm qua LeftTopPanelUI.transTempUI
        local leftTopUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("LeftTopPanelUI") or (_G.UIID and _G.UIManager.GetUiByName(_G.UIID.LeftTopPanelUI)))
        if leftTopUI and leftTopUI.transTempUI and leftTopUI.transTempUI.btn_rightnowOnClick then
            leftTopUI.transTempUI:btn_rightnowOnClick(leftTopUI.transTempUI.btn_rightnow)
        end

        -- 4. Tìm trực tiếp GameObject btn_rightnow trên Unity Hierarchy
        if CS and CS.UnityEngine and CS.UnityEngine.GameObject and CS.UnityEngine.GameObject.Find then
            local btnObj = CS.UnityEngine.GameObject.Find("btn_rightnow")
            if btnObj and not IsObjectNil(btnObj) and btnObj.activeInHierarchy then
                local uBtn = btnObj:GetComponent(typeof(CS.UnityEngine.UI.Button)) or btnObj:GetComponent("Button")
                if uBtn and uBtn.onClick then
                    uBtn.onClick:Invoke()
                end
            end
        end
    end)
end
_G.TriggerDungeonSkipWait = TriggerDungeonSkipWait

-- Cho phép UIManager.GetUI trỏ đến UIManager.GetUiByName
pcall(function()
    if _G.UIManager and _G.UIManager.GetUiByName then
        _G.UIManager.GetUI = _G.UIManager.GetUiByName
    end
end)

-- =========================================================================
-- [BOT FARM CLIENT - FULL PIPELINE: MULTI-ROLE (1->2->3->4) & MULTI-ACCOUNT]
-- =========================================================================

_G.Bot_Running = false
_G.Mod_IsInputScriptRunning = true
_G.IsRoleCreating = false
_G.HasCreatedRoleForTarget = false
_G.Bot_IsInGameWorld = false
_G.Bot_PauseTask = false

_G.Bot_Pause = function()
    _G.Bot_PauseTask = true
    pcall(function()
        if _G.UIManager then
            if _G.UIID and _G.UIID.BagSellInfoUI then _G.UIManager.Hide(_G.UIID.BagSellInfoUI) end
            if _G.UIID and _G.UIID.PromptTipUI then _G.UIManager.Hide(_G.UIID.PromptTipUI) end
        end
    end)
    _G.Log(">>> [USER OVERRIDE] ĐÃ TẠM DỪNG BOT! Anh có thể tự do gỡ step bằng tay. Gõ _G.Bot_Resume() để tiếp tục.", true)
end

_G.Bot_Resume = function()
    _G.Bot_PauseTask = false
    _G.Log(">>> [USER OVERRIDE] ĐÃ TIẾP TỤC BOT CHẠY TỰ ĐỘNG!", true)
end

-- =========================================================================
-- CẤU HÌNH BIẾN DELAY CHỜ GIỮA CÁC STEP (MẶC ĐỊNH = 1.0s ĐỂ TEST, CÓ THỂ ĐỔI THÀNH 0.5s KHI CHẠY MƯỢT)
-- =========================================================================
_G.BOT_STEP_DELAY = 1.0
local DELAY = _G.BOT_STEP_DELAY or 1.0

local logLines = {}
local lastScreenMsg = ""
local lastScreenMsgTime = 0

local function FormatQuickMsg(rawMsg)
    local msg = tostring(rawMsg or "")
    msg = msg:gsub("^%s*[->>%*#!%s=]+", ""):gsub("[-><%*#!%s=]+$", "")
    if #msg == 0 or msg:match("^[%s=-]+$") then
        return ""
    end

    -- Bỏ qua các message nội bộ không cần hiển thị lên màn hình
    if msg:find("DỪNG CƯỜNG HÓA") or msg:find("KHO NGUYÊN LIỆU") or msg:find("HUỲNH THẠCH CHECK") 
       or msg:find("TIER MỤC TIÊU") or msg:find("ĐẬP ĐỒ") or msg:find("Không có viên nào đủ điều kiện") then
        return ""
    end

    -- Nếu message đã có format chuẩn >>> [TAG]: Body <<<
    local preTag, preBody = msg:match("^%[([^%]]+)%]%s*[:%-]?%s*(.*)$")
    if preTag and preBody and #preBody > 0 then
        return string.format(">>> [%s]: %s <<<", preTag, preBody)
    end

    if msg:find("Đang trong Game") or msg:find("Đăng nhập") or msg:find("kết nối") then
        return string.format(">>> [ĐĂNG NHẬP]: %s <<<", msg)
    elseif msg:find("Nhiệm vụ") or msg:find("Quest") or msg:find("quest") then
        return string.format(">>> [NHIỆM VỤ]: %s <<<", msg)
    elseif msg:find("mặc đồ") or msg:find("Trang bị") or msg:find("Mặc") then
        return string.format(">>> [TRANG BỊ]: %s <<<", msg)
    elseif msg:find("chuyển cường hóa") or msg:find("kế thừa") or msg:find("Chuyển") then
        return string.format(">>> [CHUYỂN ĐỒ]: %s <<<", msg)
    elseif msg:find("thu hồi") or msg:find("Thu hồi") or msg:find("rác") then
        return string.format(">>> [THU HỒI]: %s <<<", msg)
    elseif msg:find("Cường hóa") or msg:find("cường hóa") then
        return string.format(">>> [CƯỜNG HÓA]: %s <<<", msg)
    elseif msg:find("Huỳnh Thạch") or msg:find("huỳnh thạch") or msg:find("ngọc") then
        return string.format(">>> [HUỲNH THẠCH]: %s <<<", msg)
    elseif msg:find("Phó bản") or msg:find("Huyết Lâu") or msg:find("Quảng Trường Quỷ") or msg:find("phó bản") then
        return string.format(">>> [PHÓ BẢN]: %s <<<", msg)
    elseif msg:find("Rương Vàng") or msg:find("rương vàng") then
        return string.format(">>> [RƯƠNG VÀNG]: %s <<<", msg)
    elseif msg:find("Bãi farm") or msg:find("quái") or msg:find("luyện cấp") then
        return string.format(">>> [LUYỆN CẤP]: %s <<<", msg)
    elseif msg:find("Mua Máu") or msg:find("bình Máu") or msg:find("MANA") or msg:find("Mana") then
        return string.format(">>> [MUA THUỐC]: %s <<<", msg)
    end

    return string.format(">>> [BOT]: %s <<<", msg)
end

local function Log(str, showOnScreen)
    local msg = tostring(str)
    table.insert(logLines, msg)
    print("[BOT_FARM]: " .. msg)
    
    local cleanMsg = FormatQuickMsg(msg)
    if cleanMsg == "" then return end
    
    pcall(function()
        if _G.Bot_StatusTextComp and not IsObjectNil(_G.Bot_StatusTextComp) then
            _G.Bot_StatusTextComp.text = cleanMsg
        end
    end)
    
    if showOnScreen then
        local now = os.time()
        if cleanMsg ~= lastScreenMsg or (now - lastScreenMsgTime) >= 3 then
            lastScreenMsg = cleanMsg
            lastScreenMsgTime = now
            if _G.Mod_ShowTopNotice then
                _G.Mod_ShowTopNotice(cleanMsg, 4.0)
            elseif _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                pcall(function() _G.FloatingWordUtility.QuickMsg(cleanMsg) end)
            end
        end
    end
end
_G.Log = Log
_G.Bot_Log = function(msg) Log(msg, false) end

-- Cho phép QuickMsg hiển thị thông báo chuẩn format
pcall(function()
    if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
        local orig_Word_QuickMsg = _G.FloatingWordUtility.QuickMsg
        _G.FloatingWordUtility.QuickMsg = function(msg, ...)
            return orig_Word_QuickMsg(msg, ...)
        end
    end
end)

local function SaveOutput()
    local resultText = table.concat(logLines, "\n")
    pcall(function()
        local outPath = "/storage/emulated/0/Android/data/com.vnyh.gp/files/output.txt"
        local f = io.open(outPath, "w")
        if f then
            f:write(resultText)
            f:close()
        end
    end)
end

-- =========================================================================
-- KHAI BÁO FORWARD FUNCTIONS & CẤU HÌNH MAP TRAVEL
-- =========================================================================
local StartFullLoginProcess
local ConnectToTargetServer
local EnsureServerListLoaded
local StartGoldenChestProcess
local TeleportToTrainMapAndFarm
local SwitchToNextRoleOrAccount
local SelectRoleByIndex
local ForceLogoutToLogin
local DismissBlockers
local ClearAllTaskDataAndState
local RunAutoGiftcode
local AutoEvenEnhanceEquipments
local AutoEvenUpgradeGems
local AutoEquipBetterItems
local AutoBuyPotionsIfLow
local AutoBuyDailyDiamondGiftPacks
local RunPeriodicUpgradeCycle
local StartGlobal30sUpgradePipeline
local SolveBranchAndRewardsTasks
local AutoRecycleBagItems
local GetBestMonsterFarmPoint
local TeleportToBestFarmPoint
local CheckAndRunBloodCastleOrDemonPlaza
local StartNewbieQuestPipeline

-- =========================================================================
-- [CẤU HÌNH MAP TRAVEL]: BẢNG CẤU HÌNH CÁC NHIỆM VỤ CHUYỂN MAP ("ĐẾN...")
-- =========================================================================
local MAP_TRAVEL_TASKS = {
    [3050] = { name = "Devias", targetMap = 1003, x = 215, y = 45, altMaps = { 1003 } },
    [3101] = { name = "Dungeon", targetMap = 100201, x = 109, y = 247, altMaps = { 100201, 100202, 100203 } },
    [3106] = { name = "Lost Tower Tầng 2", targetMap = 100502, x = 193, y = 30, altMaps = { 100501, 100502, 100503, 100504, 100505, 100506, 100507 } },
    [3107] = { name = "Lost Tower Tầng 2", targetMap = 100502, x = 193, y = 30, altMaps = { 100501, 100502, 100503, 100504, 100505, 100506, 100507 } },
    [3200] = { name = "Atlantis", targetMap = 1008, x = 72, y = 43, altMaps = { 1008, 100801 } },
    [3224] = { name = "Aida", targetMap = 1034, x = 85, y = 8, altMaps = { 1034, 103401 } },
    [3234] = { name = "Icarus", targetMap = 1011, x = 15, y = 13, altMaps = { 1011, 101101 } },
    [3244] = { name = "Phế Tích Kanturu", targetMap = 1038, x = 20, y = 217, altMaps = { 1038, 103801 } },
    [3254] = { name = "Di Chỉ Kanturu", targetMap = 1039, x = 71, y = 106, altMaps = { 1039, 103901 } },
}
_G.MAP_TRAVEL_TASKS = MAP_TRAVEL_TASKS

-- =========================================================================
-- [MOD FEATURE]: HỆ THỐNG DANH SÁCH TÀI KHOẢN FARM TỰ ĐỘNG (MULTI-ACCOUNT PIPELINE)
-- Mô tả: Khởi tạo danh sách tài khoản theo Tiền tố (accvutmuvh...), dải STT (1..10), Server mục tiêu.
-- =========================================================================
_G.TARGET_SERVER_ID = _G.TARGET_SERVER_ID or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)
_G.TARGET_SERVER_NAME = "S" .. tostring(_G.TARGET_SERVER_ID)

local function BuildBotAccounts()
    local prefix = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_AccPrefix", "accvutmuvh")
    local sIdx = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_AccStart", 1)
    local eIdx = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_AccEnd", 10)
    local pass = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_AccPass", "12345ZXC")
    local targetSrv = _G.TARGET_SERVER_ID or CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetServer", 492)
    local domain = "gmail.com"

    if eIdx < sIdx then eIdx = sIdx end

    -- =====================================================================
    -- [MOD FEATURE]: FARM KC - UU TIEN DANH SACH ACC LAY TU WEB (DB)
    -- Mo ta: Khi da chon mot cong viec (jobCode) va da nap acc tu web thi
    --        dung thang danh sach do, KHONG sinh email theo tien to nua.
    --        Chua chon viec -> giu nguyen cach cu (sinh theo tien to + dai STT).
    -- =====================================================================
    if _G.Mod_FarmKc_WebAccounts and #_G.Mod_FarmKc_WebAccounts > 0 then
        _G.BotAccounts = _G.Mod_FarmKc_WebAccounts
        return _G.BotAccounts
    end

    _G.BotAccounts = {}
    for i = sIdx, eIdx do
        local email = string.format("%s%04d@%s", prefix, i, domain)
        table.insert(_G.BotAccounts, {
            id = i,
            stt = i,
            account = email,
            password = pass,
            targetServer = targetSrv,
            roles = {
                [1] = {
                    autoRecycleExcellence = true,
                    autoSmeltExcellenceAccessory = true,
                    autoSmeltSuit = true,
                    keepGoodLines = false,
                    maxChestBatches = 3,
                },
                [2] = {
                    autoRecycleExcellence = true,
                    autoSmeltExcellenceAccessory = true,
                    autoSmeltSuit = true,
                    keepGoodLines = false,
                    maxChestBatches = 3,
                },
                [3] = {
                    autoRecycleExcellence = true,
                    autoSmeltExcellenceAccessory = true,
                    autoSmeltSuit = true,
                    keepGoodLines = false,
                    maxChestBatches = 3,
                },
                [4] = {
                    autoRecycleExcellence = true,
                    autoSmeltExcellenceAccessory = true,
                    autoSmeltSuit = true,
                    keepGoodLines = false,
                    maxChestBatches = 3,
                }
            }
        })
    end
    return _G.BotAccounts
end
_G.BuildBotAccounts = BuildBotAccounts

_G.BotAccounts = BuildBotAccounts()

_G.CurrentAccountIndex = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_CurAccIndex", 1)
if _G.CurrentAccountIndex < 1 or _G.CurrentAccountIndex > #_G.BotAccounts then
    _G.CurrentAccountIndex = 1
end
_G.CurrentRoleIndex = 1
_G.TargetRoleIndex = 1
_G.TotalRolesInCurrentAccount = 1

local function GetCurrentAccount()
    if not _G.BotAccounts or #_G.BotAccounts == 0 then
        BuildBotAccounts()
    end
    local accIdx = _G.CurrentAccountIndex or 1
    if accIdx < 1 then accIdx = 1 end
    if accIdx > #_G.BotAccounts then accIdx = #_G.BotAccounts end
    _G.CurrentAccountIndex = accIdx
    return _G.BotAccounts[accIdx]
end
_G.GetCurrentAccount = GetCurrentAccount
if _G.Mod_UpdateServerStatusUI then pcall(_G.Mod_UpdateServerStatusUI) end

-- Hàm lấy cấu hình hợp nhất cho Role hiện tại theo RoleIndex (1, 2, 3, 4) hoặc RoleName
local function GetCurrentRoleConfig(roleIndex, roleName)
    local curAcc = GetCurrentAccount()
    local cfg = nil
    if curAcc.roles then
        -- 1. Ưu tiên tìm theo Index (1, 2, 3, 4) - Chuẩn cho API cấu hình theo mảng thứ tự
        if roleIndex and curAcc.roles[roleIndex] then
            cfg = curAcc.roles[roleIndex]
        -- 2. Tìm theo Tên (nếu có truyền tên)
        elseif roleName and curAcc.roles[roleName] then
            cfg = curAcc.roles[roleName]
        else
            for _, rCfg in pairs(curAcc.roles) do
                if type(rCfg) == "table" and rCfg.name and roleName and string.lower(tostring(rCfg.name)) == string.lower(tostring(roleName)) then
                    cfg = rCfg
                    break
                end
            end
        end
        -- 3. Mặc định fallback về role 3
        if not cfg and curAcc.roles[3] then
            cfg = curAcc.roles[3]
        end
    end

    local merged = {}
    for k, v in pairs(curAcc) do
        if k ~= "roles" then merged[k] = v end
    end
    if cfg then
        for k, v in pairs(cfg) do
            merged[k] = v
        end
    end
    return merged
end
_G.GetCurrentRoleConfig = GetCurrentRoleConfig

local function GetActiveConfig()
    local rIdx = _G.CurrentRoleIndex or 1
    _G.ActiveRoleIndex = rIdx
    _G.ActiveRoleConfig = GetCurrentRoleConfig(rIdx)
    return _G.ActiveRoleConfig
end
_G.GetActiveConfig = GetActiveConfig
_G.ActiveRoleConfig = GetActiveConfig()

local curInitAcc = GetCurrentAccount()
Log("=========================================================================")
Log(string.format("=== KHỞI ĐỘNG CHU TRÌNH BOT FARM (ACC %d/%d: %s | S%s | ROLE %d/4) ===", 
    _G.CurrentAccountIndex or 1, #_G.BotAccounts, tostring(curInitAcc.account), tostring(curInitAcc.targetServer or (_G.GetCurrentServerId and _G.GetCurrentServerId()) or 'Auto'), _G.CurrentRoleIndex or 1))
Log("Thời gian: " .. os.date("%Y-%m-%d %H:%M:%S") .. " | Step Delay: " .. tostring(DELAY) .. "s")
Log("=========================================================================")

-- Hủy bỏ các listener cũ nếu đã từng chạy
if _G.TestEventContainer then
    pcall(function() _G.TestEventContainer:UnRegistAll() end)
end
_G.TestEventContainer = EventContainer(EventManager)

-- =========================================================================
-- 2. HỆ THỐNG MÃ HÓA CHUẨN SDK (XXTEA + MD5 + BASE64)
-- =========================================================================
local SDK_SALT = "oxKddFw0opc2ayAqm-WJCfzwdukeFwMFxPy6ClJWe_s"
local SDK_SIGNATURE = "YhAY9FjSeo2WC7oeyhhoGZupa8g"

local function MD5(str)
    if CS and CS.PCUtility and CS.PCUtility.Md5 then
        return string.lower(CS.PCUtility.Md5(str))
    end
    return ""
end

local b64chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local function Base64Encode(bytes)
    local result = {}
    local len = #bytes
    for i = 1, len, 3 do
        local b1 = string.byte(bytes, i)
        local b2 = (i + 1 <= len) and string.byte(bytes, i + 1) or 0
        local b3 = (i + 2 <= len) and string.byte(bytes, i + 2) or 0
        
        local n = (b1 << 16) | (b2 << 8) | b3
        
        local c1 = (n >> 18) & 63
        local c2 = (n >> 12) & 63
        local c3 = (n >> 6) & 63
        local c4 = n & 63
        
        table.insert(result, string.sub(b64chars, c1 + 1, c1 + 1))
        table.insert(result, string.sub(b64chars, c2 + 1, c2 + 1))
        if i + 1 <= len then
            table.insert(result, string.sub(b64chars, c3 + 1, c3 + 1))
        else
            table.insert(result, "=")
        end
        if i + 2 <= len then
            table.insert(result, string.sub(b64chars, c4 + 1, c4 + 1))
        else
            table.insert(result, "=")
        end
    end
    return table.concat(result)
end

local function UrlEncode(str)
    if not str then return "" end
    str = string.gsub(str, "\n", "\r\n")
    str = string.gsub(str, "([^%w %-%_%.%~])", function(c)
        return string.format("%%%02X", string.byte(c))
    end)
    str = string.gsub(str, " ", "+")
    return str
end


-- #########################################################################
-- [MOD FEATURE]: FARM KC - HẠ TẦNG GỌI WEB (HTTP GET / POST JSON + KÝ MD5)
-- Mô tả: Toàn bộ hàm chờ sẵn để bản Farm nói chuyện với web FARM KC.
--        Chưa đặt địa chỉ web (khối cấu hình đầu file) thì mọi hàm đều trả
--        lỗi ngay lập tức mà KHÔNG gọi mạng, nên an toàn tuyệt đối.
-- LƯU Ý: bắt buộc dùng Timer.StartLoop - Timer.Start KHÔNG chạy (kiểm chứng
--        trên game thật ngày 2026-11-17).
-- #########################################################################

-- ===== Chuyển bảng Lua -> chuỗi JSON (chỉ string/number/boolean) =========
local function FarmKc_EscapeJson(v)
    v = tostring(v)
    v = string.gsub(v, '\\', '\\\\')
    v = string.gsub(v, '"', '\\"')
    v = string.gsub(v, '\n', '\\n')
    v = string.gsub(v, '\r', '\\r')
    v = string.gsub(v, '\t', '\\t')
    return v
end

-- [MOD FEATURE]: FARM KC - HO TRO MANG TRONG JSON
-- Ban cu gap table con se roi vao nhanh tostring() -> gui len web chuoi
-- "table: 0x..." (loi "Thieu jobCodes"). Nay encode dung thanh [..].
local FarmKc_ToJson

local function FarmKc_LaMang(t)
    if type(t) ~= "table" then return false end
    local n = 0
    for k, _ in pairs(t) do
        if type(k) ~= "number" then return false end
        n = n + 1
    end
    return n == #t
end

local function FarmKc_GiaTriJson(v)
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return tostring(v)
    elseif type(v) == "boolean" then
        return v and "true" or "false"
    elseif type(v) == "table" then
        if FarmKc_LaMang(v) then
            local phan = {}
            for _, x in ipairs(v) do table.insert(phan, FarmKc_GiaTriJson(x)) end
            return "[" .. table.concat(phan, ",") .. "]"
        end
        return FarmKc_ToJson(v)
    end
    return '"' .. FarmKc_EscapeJson(v) .. '"'
end

FarmKc_ToJson = function(tbl)
    if type(tbl) ~= "table" then return "{}" end
    if FarmKc_LaMang(tbl) then return FarmKc_GiaTriJson(tbl) end
    local keys = {}
    for k, _ in pairs(tbl) do table.insert(keys, tostring(k)) end
    table.sort(keys)
    local parts = {}
    for _, k in ipairs(keys) do
        table.insert(parts, '"' .. FarmKc_EscapeJson(k) .. '":' .. FarmKc_GiaTriJson(tbl[k]))
    end
    return "{" .. table.concat(parts, ",") .. "}"
end
_G.FarmKc_ToJson = FarmKc_ToJson

-- ===== Đọc JSON đơn giản (đủ cho phản hồi của web FARM KC) ==============
-- Trả về bảng phẳng: chuỗi, số, true/false/null.
local function FarmKc_ParseJson(str)
    if type(str) ~= "string" or str == "" then return nil end
    local obj = {}
    -- "key":"gia tri co the chua \" "
    for k, v in string.gmatch(str, '"([^"]-)"%s*:%s*"(.-)"') do
        obj[k] = (string.gsub(v, '\\"', '"'))
    end
    -- "key":123  /  "key":-1.5
    for k, v in string.gmatch(str, '"([^"]-)"%s*:%s*(%-?%d+%.?%d*)%s*[,}]') do
        if obj[k] == nil then obj[k] = tonumber(v) end
    end
    -- "key":true / false / null
    for k, v in string.gmatch(str, '"([^"]-)"%s*:%s*(%a+)%s*[,}]') do
        if obj[k] == nil then
            if v == "true" then obj[k] = true
            elseif v == "false" then obj[k] = false
            elseif v == "null" then obj[k] = nil end
        end
    end
    return obj
end
_G.FarmKc_ParseJson = FarmKc_ParseJson

-- ===== Thời điểm hiện tại (giây) để ký ==================================
local function FarmKc_Now()
    local t = 0
    pcall(function()
        if _G.Time and _G.Time.GetServerSecondTime then t = tonumber(_G.Time.GetServerSecondTime()) or 0 end
    end)
    -- Ở màn login hàm trên trả số nhỏ (uptime) -> lấy os.time() thay thế
    if t < 1000000000 then t = os.time() end
    return math.floor(t)
end
_G.FarmKc_Now = FarmKc_Now

-- ===== Ký MD5: MD5(nối các tham số .. ts .. Salt) =======================
-- Thứ tự tham số PHẢI khớp tuyệt đối với web (xem bảng trong FARM_KC_LUA_PLAN.md)
local function FarmKc_Sign(parts, ts)
    local joined = ""
    for _, p in ipairs(parts or {}) do
        if p == nil then joined = joined .. "" else joined = joined .. tostring(p) end
    end
    local raw = joined .. tostring(ts) .. tostring(_G.FarmKc_Config.Salt)
    return MD5(raw)
end
_G.FarmKc_Sign = FarmKc_Sign

-- ===== Lõi gọi mạng: dùng chung cho GET và POST =========================
-- onDone(ok, obj, rawText, errMsg)
local function FarmKc_Send(req, onDone)
    local finished = false
    local function finish(ok, obj, raw, err)
        if finished then return end
        finished = true
        pcall(function() req:Dispose() end)
        if onDone then pcall(onDone, ok, obj, raw, err) end
    end

    local okStart = pcall(function() req:SendWebRequest() end)
    if not okStart then finish(false, nil, "", "Khong gui duoc request"); return end

    if not (_G.Timer and _G.Timer.StartLoop) then
        finish(false, nil, "", "Timer.StartLoop khong kha dung")
        return
    end

    local timeout = tonumber(_G.FarmKc_Config.HttpTimeout) or 10
    local maxTicks = math.floor(timeout / 0.1) + 5
    local ticks = 0
    local timerObj
    timerObj = _G.Timer.StartLoop(0.1, maxTicks, function()
        if finished then return end
        ticks = ticks + 1
        local isDone = false
        pcall(function() isDone = req.isDone end)

        if isDone then
            if timerObj and timerObj.Stop then pcall(function() timerObj:Stop() end) end
            local raw = ""
            pcall(function()
                if req.downloadHandler then raw = req.downloadHandler.text or "" end
            end)
            if raw == "" then
                finish(false, nil, "", "Web khong tra ve du lieu")
            else
                finish(true, FarmKc_ParseJson(raw), raw, nil)
            end
        elseif ticks >= maxTicks then
            if timerObj and timerObj.Stop then pcall(function() timerObj:Stop() end) end
            finish(false, nil, "", "Qua thoi gian cho (" .. tostring(timeout) .. "s)")
        end
    end)
end

-- ===== GET ==============================================================
local function FarmKc_Get(path, queryTbl, onDone)
    local ready, info = _G.FarmKc_IsReady()
    if not ready then
        if onDone then pcall(onDone, false, nil, "", info) end
        return
    end

    local url = _G.FarmKc_GetBaseUrl() .. tostring(path)
    local qs = {}
    local keys = {}
    for k, _ in pairs(queryTbl or {}) do table.insert(keys, tostring(k)) end
    table.sort(keys)
    for _, k in ipairs(keys) do
        table.insert(qs, UrlEncode(k) .. "=" .. UrlEncode(tostring(queryTbl[k])))
    end
    if #qs > 0 then url = url .. "?" .. table.concat(qs, "&") end

    local okReq, req = pcall(function()
        local r = CS.UnityEngine.Networking.UnityWebRequest.Get(url)
        r.timeout = tonumber(_G.FarmKc_Config.HttpTimeout) or 10
        return r
    end)
    if not okReq or not req then
        if onDone then pcall(onDone, false, nil, "", "Khong tao duoc UnityWebRequest") end
        return
    end
    FarmKc_Send(req, onDone)
end
_G.FarmKc_Get = FarmKc_Get

-- ===== POST JSON ========================================================
-- Base64 thuan Lua - dung cho cach du phong tao mang byte.
-- (CS.System.Text.Encoding.UTF8:GetBytes KHONG chay duoc tren XLua ban nay:
--  loi "invalid arguments to GetBytes" - da kiem chung 2026-11-18.)
local FARMKC_B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local function FarmKc_LuaBase64(data)
    local result = {}
    local len = #data
    for i = 1, len, 3 do
        local b1 = string.byte(data, i)
        local b2 = (i + 1 <= len) and string.byte(data, i + 1) or 0
        local b3 = (i + 2 <= len) and string.byte(data, i + 2) or 0
        local n = (b1 << 16) | (b2 << 8) | b3
        local c1, c2, c3, c4 = (n >> 18) & 63, (n >> 12) & 63, (n >> 6) & 63, n & 63
        table.insert(result, string.sub(FARMKC_B64, c1 + 1, c1 + 1))
        table.insert(result, string.sub(FARMKC_B64, c2 + 1, c2 + 1))
        table.insert(result, (i + 1 <= len) and string.sub(FARMKC_B64, c3 + 1, c3 + 1) or "=")
        table.insert(result, (i + 2 <= len) and string.sub(FARMKC_B64, c4 + 1, c4 + 1) or "=")
    end
    return table.concat(result)
end

-- ===== POST JSON ========================================================
-- CACH CHINH: UnityWebRequest.Put(url, chuoi) roi doi method = "POST".
--   Put nhan THANG chuoi nen khong can GetBytes (ham do hong tren XLua).
-- CACH DU PHONG: Convert.FromBase64String(base64 tu Lua) -> UploadHandlerRaw.
-- Ca hai da kiem chung tren game that ngay 2026-11-18 (T3c).
local function FarmKc_PostJson(path, bodyTbl, onDone)
    local ready, info = _G.FarmKc_IsReady()
    if not ready then
        if onDone then pcall(onDone, false, nil, "", info) end
        return
    end

    local url = _G.FarmKc_GetBaseUrl() .. tostring(path)
    local jsonStr = FarmKc_ToJson(bodyTbl)
    local timeout = tonumber(_G.FarmKc_Config.HttpTimeout) or 10
    local N = CS.UnityEngine.Networking

    -- Cach chinh: Put + doi method
    local okReq, req = pcall(function()
        local r = N.UnityWebRequest.Put(url, jsonStr)
        r.method = "POST"
        r.downloadHandler = N.DownloadHandlerBuffer()
        r:SetRequestHeader("Content-Type", "application/json")
        r.timeout = timeout
        return r
    end)

    -- Cach du phong: base64 -> byte[] -> UploadHandlerRaw
    if not okReq or not req then
        okReq, req = pcall(function()
            local bytes = CS.System.Convert.FromBase64String(FarmKc_LuaBase64(jsonStr))
            local r = N.UnityWebRequest(url, "POST")
            r.uploadHandler = N.UploadHandlerRaw(bytes)
            r.downloadHandler = N.DownloadHandlerBuffer()
            r:SetRequestHeader("Content-Type", "application/json")
            r.timeout = timeout
            return r
        end)
    end

    if not okReq or not req then
        if onDone then pcall(onDone, false, nil, "", "Khong tao duoc POST request") end
        return
    end
    FarmKc_Send(req, onDone)
end
_G.FarmKc_PostJson = FarmKc_PostJson

-- #########################################################################
-- [MOD FEATURE]: FARM KC - 4 HÀM GỌI API CHỜ SẴN
-- Thứ tự ký đã chốt với web ở P1, KHÔNG được đổi.
-- Mọi hàm đều có onDone(ok, data, errMsg) và KHÔNG BAO GIỜ làm nghẽn luồng farm.
-- #########################################################################

-- 1) Kiểm tra acc Lv200 trước khi đăng nhập (ký: email + serverId)
_G.FarmKc_Api_GetInviter = function(email, serverId, createdBy, onDone)
    local ts = FarmKc_Now()
    FarmKc_Get(_G.FarmKc_Config.Api.GetInviter, {
        email = email, serverId = serverId, createdBy = createdBy,
        ts = ts, sign = FarmKc_Sign({ email, serverId }, ts),
    }, function(ok, obj, raw, err)
        if onDone then pcall(onDone, ok and obj ~= nil, obj, err or (obj and obj.error)) end
    end)
end

-- 2) Báo cáo acc Lv200 (ký: email + serverId + roleId + inviteCode + gameInviteNum)
_G.FarmKc_Api_ReportInviter = function(info, createdBy, onDone)
    local ts = FarmKc_Now()
    local body = {
        email = info.email, password = info.password,
        serverId = info.serverId, serverName = info.serverName,
        roleId = info.roleId, roleName = info.roleName, level = info.level,
        inviteCode = info.code, gameInviteNum = info.num,
        unboundGold = info.unboundGold, unboundDiamond = info.unboundDiamond,
        goldVoucher = info.goldVoucher or 0,
        packBought = info.packBought or 0,   -- so goi kim cuong vua mua duoc lan nay
        createdBy = createdBy, ts = ts,
        sign = FarmKc_Sign({ info.email, info.serverId, info.roleId, info.code, info.num }, ts),
    }
    FarmKc_PostJson(_G.FarmKc_Config.Api.ReportInviter, body, function(ok, obj, raw, err)
        if onDone then pcall(onDone, ok and obj ~= nil and obj.ok == true, obj, err or (obj and obj.error)) end
    end)
end

-- =========================================================================
-- [MOD FEATURE]: FARM KC - BO DOC JSON DAY DU (MANG + OBJECT LONG NHAU)
-- Mo ta: FarmKc_ParseJson cu chi doc duoc cap "key": "giatri" phang, nen
--        cac API moi tra ve MANG ("jobs": [...], "accounts": [...]) thi mat
--        sach du lieu. Ham nay doc dung chuan JSON, tra ve bang Lua.
--        Giu nguyen ham cu de cac API cu khong bi anh huong.
-- =========================================================================
local function FarmKc_JsonDoc(str)
    if type(str) ~= "string" or str == "" then return nil, "chuoi rong" end

    local i = 1
    local n = #str

    local function loiTai(msg)
        return nil, (tostring(msg) .. " tai vi tri " .. tostring(i))
    end

    local function boTrang()
        while i <= n do
            local c = string.sub(str, i, i)
            if c == " " or c == "\t" or c == "\n" or c == "\r" then
                i = i + 1
            else
                break
            end
        end
    end

    local docGiaTri  -- khai bao truoc de cac ham duoi goi duoc

    -- Chuoi: xu ly \" \\ \/ \n \t \r \b \f va \uXXXX
    local function docChuoi()
        if string.sub(str, i, i) ~= '"' then return loiTai("mong doi dau nhay") end
        i = i + 1
        local phan = {}
        while i <= n do
            local c = string.sub(str, i, i)
            if c == '"' then
                i = i + 1
                return table.concat(phan)
            elseif c == "\\" then
                local k = string.sub(str, i + 1, i + 1)
                if k == "n" then phan[#phan + 1] = "\n"
                elseif k == "t" then phan[#phan + 1] = "\t"
                elseif k == "r" then phan[#phan + 1] = "\r"
                elseif k == "b" then phan[#phan + 1] = "\b"
                elseif k == "f" then phan[#phan + 1] = "\f"
                elseif k == "u" then
                    local hex = string.sub(str, i + 2, i + 5)
                    local ma = tonumber(hex, 16)
                    i = i + 4
                    if ma then
                        -- utf8.char khong chac co tren xLua -> tu ma hoa UTF-8
                        if ma < 0x80 then
                            phan[#phan + 1] = string.char(ma)
                        elseif ma < 0x800 then
                            phan[#phan + 1] = string.char(
                                0xC0 + math.floor(ma / 0x40), 0x80 + (ma % 0x40))
                        else
                            phan[#phan + 1] = string.char(
                                0xE0 + math.floor(ma / 0x1000),
                                0x80 + (math.floor(ma / 0x40) % 0x40),
                                0x80 + (ma % 0x40))
                        end
                    end
                else
                    phan[#phan + 1] = k
                end
                i = i + 2
            else
                phan[#phan + 1] = c
                i = i + 1
            end
        end
        return loiTai("chuoi khong dong")
    end

    local function docSo()
        local dau = i
        while i <= n do
            local c = string.sub(str, i, i)
            if string.find(c, "[%d%+%-%.eE]") then i = i + 1 else break end
        end
        return tonumber(string.sub(str, dau, i - 1))
    end

    local function docMang()
        i = i + 1  -- bo qua [
        local t = {}
        boTrang()
        if string.sub(str, i, i) == "]" then i = i + 1; return t end
        while i <= n do
            boTrang()
            local v = docGiaTri()
            t[#t + 1] = v
            boTrang()
            local c = string.sub(str, i, i)
            i = i + 1
            if c == "]" then return t end
            if c ~= "," then return loiTai("mong doi , hoac ] trong mang") end
        end
        return loiTai("mang khong dong")
    end

    local function docObject()
        i = i + 1  -- bo qua {
        local t = {}
        boTrang()
        if string.sub(str, i, i) == "}" then i = i + 1; return t end
        while i <= n do
            boTrang()
            local k = docChuoi()
            if k == nil then return loiTai("khoa khong hop le") end
            boTrang()
            if string.sub(str, i, i) ~= ":" then return loiTai("mong doi dau :") end
            i = i + 1
            boTrang()
            t[k] = docGiaTri()
            boTrang()
            local c = string.sub(str, i, i)
            i = i + 1
            if c == "}" then return t end
            if c ~= "," then return loiTai("mong doi , hoac } trong object") end
        end
        return loiTai("object khong dong")
    end

    docGiaTri = function()
        boTrang()
        local c = string.sub(str, i, i)
        if c == "{" then return docObject() end
        if c == "[" then return docMang() end
        if c == '"' then return docChuoi() end
        if string.sub(str, i, i + 3) == "true" then i = i + 4; return true end
        if string.sub(str, i, i + 4) == "false" then i = i + 5; return false end
        if string.sub(str, i, i + 3) == "null" then i = i + 4; return nil end
        return docSo()
    end

    local ok, kq = pcall(docGiaTri)
    if not ok then return nil, tostring(kq) end
    return kq
end
_G.FarmKc_JsonDoc = FarmKc_JsonDoc

-- =========================================================================
-- [MOD FEATURE]: FARM KC - API CONG VIEC DUOC GIAO
-- Mo ta: Sau khi nguoi dung bam KIEM TRA DANG NHAP, mod hoi web xem tai khoan
--        nay duoc giao nhung block nao (level + server + dai STT), roi tu dien
--        vao panel. Moi block co mot ma dinh danh jobCode.
-- =========================================================================

-- Lay ID may (de web biet gia lap nao dang giu cong viec)
-- =========================================================================
-- [MOD FEATURE]: ID MAY PHAI DUY NHAT CHO TUNG GIA LAP
-- LDPlayer nhan ban tu cung mot anh dia -> `deviceUniqueIdentifier` GIONG HET
-- nhau. Server tuong hai may la mot, cho nhan chong cung mot tai khoan
-- -> hai gia lap cay trung acc.
-- Nay: lan dau chay tu sinh mot ID RIENG (gio + ngau nhien + id may) roi nho
-- vao PlayerPrefs. Nhan ban may ao sau do van trung -> dung nut "ĐỔI ID MÁY"
-- tren panel de tach ra.
-- =========================================================================
_G.FarmKc_DeviceId = function()
    local id = ""
    pcall(function()
        id = tostring(CS.UnityEngine.PlayerPrefs.GetString("Mod_FarmKc_DeviceId_v2", ""))
    end)
    if id ~= "" then return id end

    -- =====================================================================
    -- [MOD FEATURE]: DUNG GUID CUA .NET, KHONG DUNG math.random
    -- Ban cu seed bang os.time() + os.clock(): hai gia lap khoi dong gan nhu
    -- cung luc -> CUNG SEED -> CUNG DAY SO -> CUNG ID. Server tuong hai may la
    -- mot va cho nhan chong tai khoan (ca 20 acc ve mot deviceId).
    -- Guid.NewGuid() cua .NET khong phu thuoc dong ho nen khong the trung.
    -- =====================================================================
    local goc = ""
    pcall(function()
        goc = tostring(CS.UnityEngine.SystemInfo.deviceUniqueIdentifier or "")
    end)
    if goc == "" then goc = "unknown" end

    local guid = ""
    pcall(function() guid = tostring(CS.System.Guid.NewGuid():ToString()) end)
    if guid == "" then
        -- Du phong: ghep nhieu nguon it trung hon
        pcall(function()
            math.randomseed(os.time() + math.floor(os.clock() * 100000)
                + tonumber(tostring({}):sub(8), 16) % 100000)
        end)
        guid = string.format("%d-%d-%d", os.time(), math.random(1, 2147483647),
            math.random(1, 2147483647))
    end

    id = string.sub(goc, 1, 6) .. "-" .. guid

    pcall(function()
        CS.UnityEngine.PlayerPrefs.SetString("Mod_FarmKc_DeviceId_v2", id)
        CS.UnityEngine.PlayerPrefs.Save()
    end)
    return id
end

-- Tach ID khi may ao duoc nhan ban (hai may dang dung chung mot ID)
_G.FarmKc_DoiDeviceId = function()
    pcall(function()
        CS.UnityEngine.PlayerPrefs.DeleteKey("Mod_FarmKc_DeviceId_v2")
        CS.UnityEngine.PlayerPrefs.Save()
    end)
    local moi = _G.FarmKc_DeviceId()
    if _G.FarmKc_Nhat then
        _G.FarmKc_Nhat(">>> [FARM KC] Da doi ID may thanh: " .. tostring(moi) .. " <<<")
    end
    return moi
end

_G.FarmKc_DeviceName = function()
    local ten = ""
    pcall(function() ten = tostring(CS.UnityEngine.SystemInfo.deviceName or "") end)
    if ten == "" or ten == "<unknown>" then
        pcall(function() ten = tostring(CS.UnityEngine.SystemInfo.deviceModel or "") end)
    end
    if ten == "" then ten = "May khong ten" end
    return ten
end

-- 5) Dang nhap tai khoan FARM KC + lay danh sach cong viec
--    (ky: username + password)
_G.FarmKc_Api_GetJobs = function(username, password, onDone)
    local ts = FarmKc_Now()
    FarmKc_Get(_G.FarmKc_Config.Api.Jobs, {
        username = username, password = password,
        deviceId = _G.FarmKc_DeviceId(),
        ts = ts, sign = FarmKc_Sign({ username, password }, ts),
    }, function(ok, obj, raw, err)
        -- Phai doc lai bang bo doc day du: "jobs" la MANG
        local du = nil
        if ok and raw and raw ~= "" then du = FarmKc_JsonDoc(raw) end
        if du == nil then du = obj end
        if onDone then
            pcall(onDone, ok and du ~= nil and du.ok == true, du, err or (du and du.error))
        end
    end)
end

-- 6) Lay danh sach acc game cua mot cong viec (ky: jobCode)
_G.FarmKc_Api_GetJobAccounts = function(jobCode, afterStt, take, onDone)
    local ts = FarmKc_Now()
    FarmKc_Get(_G.FarmKc_Config.Api.JobAccounts, {
        jobCode = jobCode,
        deviceId = _G.FarmKc_DeviceId(),
        deviceName = _G.FarmKc_DeviceName(),
        afterStt = afterStt or 0,
        take = take or 50,
        ts = ts, sign = FarmKc_Sign({ jobCode }, ts),
    }, function(ok, obj, raw, err)
        -- "accounts" la MANG -> doc lai bang bo doc day du
        local du = nil
        if ok and raw and raw ~= "" then du = FarmKc_JsonDoc(raw) end
        if du == nil then du = obj end
        if onDone then
            pcall(onDone, ok and du ~= nil and du.ok == true, du, err or (du and du.error))
        end
    end)
end

-- 7) Nhip tim + con tro chay (ky: jobCode + cursorStt)
_G.FarmKc_Api_JobHeartbeat = function(jobCode, cursorStt, trangThai, onDone)
    local ts = FarmKc_Now()
    cursorStt = tonumber(cursorStt) or 0
    FarmKc_PostJson(_G.FarmKc_Config.Api.JobHeartbeat, {
        jobCode = jobCode,
        deviceId = _G.FarmKc_DeviceId(),
        deviceName = _G.FarmKc_DeviceName(),
        cursorStt = cursorStt,
        status = trangThai or "RUNNING",
        ts = ts, sign = FarmKc_Sign({ jobCode, cursorStt }, ts),
    }, function(ok, obj, raw, err)
        if onDone then
            pcall(onDone, ok and obj ~= nil and obj.ok == true, obj, err or (obj and obj.error))
        end
    end)
end

-- =========================================================================
-- [MOD FEATURE]: FARM KC - XIN MOT LO TAI KHOAN (LEASE 15 PHUT)
-- Khac han job-claim cu: KHONG khoa ca may chu, chi giu DUNG N tai khoan.
-- Nho vay 2 gia lap co the cung cay mot may chu ma khong dam nhau:
-- may A giu 5 acc, may B van xin duoc 20 acc con lai.
-- Ky: MD5(username + serverId + soLuong + ts + SALT)
-- =========================================================================
_G.FarmKc_Api_LeaseClaim = function(username, password, mode, serverId, soLuong, onDone)
    local ts = FarmKc_Now()
    serverId = tonumber(serverId) or 0
    soLuong = tonumber(soLuong) or 0
    FarmKc_PostJson(_G.FarmKc_Config.Api.LeaseClaim, {
        username = username, password = password,
        mode = tostring(mode or "200"),
        serverId = serverId, soLuong = soLuong,
        deviceId = _G.FarmKc_DeviceId(), deviceName = _G.FarmKc_DeviceName(),
        ts = ts, sign = FarmKc_Sign({ username, serverId, soLuong }, ts),
    }, function(ok, obj, raw, err)
        local du = nil
        if ok and raw and raw ~= "" then du = FarmKc_JsonDoc(raw) end
        if du == nil then du = obj end
        if onDone then
            pcall(onDone, ok and du ~= nil and du.ok == true, du, err or (du and du.error))
        end
    end)
end

-- Gia han lo dang giu (nhip tim), hoac NHA ngay khi bam KET THUC (nha = true)
-- Ky: MD5(deviceId + serverId + ts + SALT)
_G.FarmKc_Api_LeaseKeep = function(mode, serverId, nha, onDone)
    local ts = FarmKc_Now()
    serverId = tonumber(serverId) or 0
    local dev = _G.FarmKc_DeviceId()
    FarmKc_PostJson(_G.FarmKc_Config.Api.LeaseKeep, {
        mode = tostring(mode or "200"), serverId = serverId,
        deviceId = dev, nha = (nha == true),
        ts = ts, sign = FarmKc_Sign({ dev, serverId }, ts),
    }, function(ok, obj, raw, err)
        if onDone then
            pcall(onDone, ok and obj ~= nil and obj.ok == true, obj, err or (obj and obj.error))
        end
    end)
end

-- 8) Khoa NHIEU cong viec cung luc (ky: jobCodes noi bang dau phay + deviceId)
--    Dung khi nguoi dung chon nhieu viec de chay tuan tu: khoa het ngay tu
--    luc chon, khong de may khac cuop mat trong luc dang xep hang.
_G.FarmKc_Api_JobClaim = function(dsMaViec, onDone)
    local ts = FarmKc_Now()
    local ma = table.concat(dsMaViec or {}, ",")
    FarmKc_PostJson(_G.FarmKc_Config.Api.JobClaim, {
        jobCodes = dsMaViec or {},
        deviceId = _G.FarmKc_DeviceId(),
        deviceName = _G.FarmKc_DeviceName(),
        ts = ts, sign = FarmKc_Sign({ ma, _G.FarmKc_DeviceId() }, ts),
    }, function(ok, obj, raw, err)
        local du = nil
        if ok and raw and raw ~= "" then du = FarmKc_JsonDoc(raw) end
        if du == nil then du = obj end
        if onDone then
            pcall(onDone, ok and du ~= nil and du.ok == true, du, err or (du and du.error))
        end
    end)
end

-- 9) Nhip tim co kem CA HANG DOI -> giu khoa cho ca cac viec dang xep hang
_G.FarmKc_Api_JobHeartbeatHangDoi = function(jobCode, cursorStt, trangThai, dsMaViec, onDone)
    local ts = FarmKc_Now()
    cursorStt = tonumber(cursorStt) or 0
    FarmKc_PostJson(_G.FarmKc_Config.Api.JobHeartbeat, {
        jobCode = jobCode,
        jobCodes = dsMaViec or {},
        deviceId = _G.FarmKc_DeviceId(),
        deviceName = _G.FarmKc_DeviceName(),
        cursorStt = cursorStt,
        status = trangThai or "RUNNING",
        ts = ts, sign = FarmKc_Sign({ jobCode, cursorStt }, ts),
    }, function(ok, obj, raw, err)
        if onDone then
            pcall(onDone, ok and obj ~= nil and obj.ok == true, obj, err or (obj and obj.error))
        end
    end)
end

-- =========================================================================
-- [MOD FEATURE]: FARM KC - NAP DANH SACH ACC GAME TU WEB (DB)
-- Mo ta: Lay acc trong dai STT cua cong viec dang chon, web da bo san cac
--        acc lam xong roi. Lay theo tung lo 200 dong cho toi het.
--        Ket qua do vao _G.Mod_FarmKc_WebAccounts roi goi BuildBotAccounts().
-- =========================================================================
local FARMKC_VAI_MACDINH = {
    autoRecycleExcellence = true,
    autoSmeltExcellenceAccessory = true,
    autoSmeltSuit = true,
    keepGoodLines = false,
    maxChestBatches = 3,
}

local function FarmKc_TaoVai()
    local t = {}
    for i = 1, 4 do
        t[i] = {
            autoRecycleExcellence = FARMKC_VAI_MACDINH.autoRecycleExcellence,
            autoSmeltExcellenceAccessory = FARMKC_VAI_MACDINH.autoSmeltExcellenceAccessory,
            autoSmeltSuit = FARMKC_VAI_MACDINH.autoSmeltSuit,
            keepGoodLines = FARMKC_VAI_MACDINH.keepGoodLines,
            maxChestBatches = FARMKC_VAI_MACDINH.maxChestBatches,
        }
    end
    return t
end

-- Nap toan bo acc cua cong viec dang chon. onDone(ok, soAcc, loi)
-- =========================================================================
-- [MOD FEATURE]: XIN TAI KHOAN BANG LEASE (KHOA TUNG ACC)
-- Truoc day lay CA DAI cua may chu roi khoa ca may chu -> may thu hai nhin
-- thay the DO, khong cay duoc gi du kho con 20 acc.
-- Nay chi xin DUNG N acc va server khoa dung N acc do trong 15 phut:
--   may A giu 5 acc  ->  may B van xin duoc 20 acc con lai cung may chu.
-- Lease tu het han neu may tat/treo, acc tu ve kho, khong ai phai go tay.
-- =========================================================================
_G.Mod_FarmKc_NapAccTuWeb = function(onDone)
    local j = _G.Mod_FarmKc_Job
    if not j then
        if onDone then pcall(onDone, false, 0, "Chua chon may chu") end
        return
    end

    local u, m = "", ""
    pcall(function()
        if _G.Mod_FarmKc_GetWebUsername then u = _G.Mod_FarmKc_GetWebUsername() end
        m = CS.UnityEngine.PlayerPrefs.GetString("Mod_Farm_WebPassword", "")
    end)
    if u == "" or m == "" then
        if onDone then pcall(onDone, false, 0, "Chua dang nhap") end
        return
    end

    local mode = (tonumber(j.farmLevel) == 200) and "200" or "50"
    local sv = tonumber(j.serverId) or 0
    local soXin = tonumber(_G.Mod_FarmKc_SoLuong) or 0
    if soXin <= 0 then
        soXin = tonumber(j.conLai)
            or math.max(0, (tonumber(j.tongAcc) or 0) - (tonumber(j.daXong) or 0))
    end
    if soXin <= 0 then
        if onDone then pcall(onDone, false, 0, "May chu nay het tai khoan chua cay") end
        return
    end

    _G.FarmKc_Api_LeaseClaim(u, m, mode, sv, soXin, function(ok, obj, err)
        if not ok or not obj then
            if onDone then pcall(onDone, false, 0, err or "Khong xin duoc tai khoan") end
            return
        end

        local gom = {}
        for _, a in ipairs(obj.accounts or {}) do
            local stt = tonumber(a.stt) or 0
            table.insert(gom, {
                id = stt, stt = stt,
                account = tostring(a.email or ""),
                password = tostring(a.password or ""),
                targetServer = sv,
                jobCode = tostring(j.jobCode or ""),
                roles = FarmKc_TaoVai(),
            })
        end

        _G.Mod_FarmKc_SoAccPhien = #gom
        -- [MOD FEATURE]: acc ACTIVE = da co ma moi, chi vao kiem tra du 5 luot
        -- moi chua roi ra ngay (khong cay lai). Xep cuoi lo.
        _G.Mod_FarmKc_SoChoNguoiMoi = tonumber(obj.soChoNguoiMoi) or 0
        _G.Mod_FarmKc_WebAccounts = gom
        _G.Mod_FarmKc_PhienDaChay = 0
        _G.Mod_FarmKc_LeaseMode = mode
        _G.Mod_FarmKc_LeaseServer = sv

        pcall(function()
            if sv > 0 then
                _G.TARGET_SERVER_ID = sv
                _G.TARGET_SERVER_NAME = "S" .. tostring(sv)
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_TargetServer", sv)
                CS.UnityEngine.PlayerPrefs.Save()
            end
        end)
        pcall(function() if _G.BuildBotAccounts then _G.BuildBotAccounts() end end)

        _G.CurrentAccountIndex = 1
        pcall(function()
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_CurAccIndex", 1)
            CS.UnityEngine.PlayerPrefs.Save()
        end)

        if _G.FarmKc_Nhat then
            _G.FarmKc_Nhat(string.format(
                ">>> [FARM KC] Xin %d acc -> nhan %d acc (S%s, Lv%s) · %d acc cho nguoi moi <<<",
                soXin, #gom, tostring(sv), mode, tonumber(obj.soChoNguoiMoi) or 0))
        end
        if onDone then pcall(onDone, true, #gom, nil) end
    end)
end

_G.Mod_FarmKc_NapAccTuWeb_Cu = function(onDone)
    local ma = tostring(_G.Mod_Farm_JobCode or "")
    if ma == "" then
        if onDone then pcall(onDone, false, 0, "Chua chon cong viec") end
        return
    end

    local gom = {}
    local LO = 200
    local TRAN = 5000  -- chan vong lap vo han

    local function LayTiep(afterStt)
        _G.FarmKc_Api_GetJobAccounts(ma, afterStt, LO, function(ok, obj, err)
            if not ok or not obj then
                if onDone then pcall(onDone, false, #gom, err or "Khong goi duoc web") end
                return
            end

            local ds = obj.accounts or {}
            local sttCuoi = afterStt
            for _, a in ipairs(ds) do
                local stt = tonumber(a.stt) or 0
                table.insert(gom, {
                    id = stt,
                    stt = stt,
                    account = tostring(a.email or ""),
                    password = tostring(a.password or ""),
                    targetServer = tonumber(a.serverId) or tonumber(obj.serverId) or 0,
                    jobCode = ma,
                    roles = FarmKc_TaoVai(),
                })
                if stt > sttCuoi then sttCuoi = stt end
            end

            -- Con nua thi lay tiep lo sau
            if #ds >= LO and #gom < TRAN and sttCuoi > afterStt then
                LayTiep(sttCuoi)
                return
            end

            -- =================================================================
            -- [MOD FEATURE]: CAT DANH SACH THEO SO LUONG KHACH DAT
            -- Truoc day nap CA DAI roi chay het -> khach nhap "cay 10 acc" ma
            -- bot van chay 25 acc ("chay lung tung"). Nay cat dung N acc dau,
            -- va luu lai de biet phien nay gom nhung acc nao.
            -- N = 0 hoac lon hon so acc con lai -> lay het.
            -- =================================================================
            local soDat = tonumber(_G.Mod_FarmKc_SoLuong) or 0
            if soDat > 0 and soDat < #gom then
                local cat = {}
                for k = 1, soDat do cat[k] = gom[k] end
                gom = cat
            end
            _G.Mod_FarmKc_SoAccPhien = #gom

            _G.Mod_FarmKc_WebAccounts = gom
            -- Nap lai danh sach = bat dau phien moi -> dem lai tu 0
            _G.Mod_FarmKc_PhienDaChay = 0
            -- So lieu CA DAI, de panel hien dung "con lai / tong" chu khong
            -- phai chi so acc vua tai ve (acc da xong khong duoc tra ve nua)
            _G.Mod_FarmKc_JobTong   = tonumber(obj.tongTrongDai) or #gom
            _G.Mod_FarmKc_JobDaXong = tonumber(obj.daXong) or 0
            _G.Mod_Farm_JobServerId = tonumber(obj.serverId) or _G.Mod_Farm_JobServerId
            pcall(function()
                if (tonumber(obj.serverId) or 0) > 0 then
                    _G.TARGET_SERVER_ID = tonumber(obj.serverId)
                    _G.TARGET_SERVER_NAME = "S" .. tostring(_G.TARGET_SERVER_ID)
                    CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_TargetServer", _G.TARGET_SERVER_ID)
                    CS.UnityEngine.PlayerPrefs.Save()
                end
            end)

            pcall(function() if _G.BuildBotAccounts then _G.BuildBotAccounts() end end)

            -- Chay lai tu dau danh sach vua nap
            _G.CurrentAccountIndex = 1
            pcall(function()
                CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_CurAccIndex", 1)
                CS.UnityEngine.PlayerPrefs.Save()
            end)

            if onDone then pcall(onDone, true, #gom, nil) end
        end)
    end

    LayTiep(0)
end

-- Bao nhip tim + STT dang chay toi (Main.lua goi moi khi doi acc)
_G.Mod_FarmKc_BaoNhipTim = function(stt, trangThai)
    local ma = tostring(_G.Mod_Farm_JobCode or "")
    if ma == "" then return end
    -- Main.lua goi ham nay moi khi chay XONG mot acc (thanh cong hay that bai)
    -- -> dem so acc da thuc hien trong phien hien tai. Tam dung thi khong dem.
    if trangThai ~= "PAUSED" then
        _G.Mod_FarmKc_PhienDaChay = (tonumber(_G.Mod_FarmKc_PhienDaChay) or 0) + 1
    end
    -- [MOD FEATURE]: gia han LEASE cua lo acc dang giu (15 phut moi lan).
    -- May treo/tat -> het han -> acc tu ve kho cho may khac nhat.
    pcall(function()
        if _G.FarmKc_Api_LeaseKeep and (tonumber(_G.Mod_FarmKc_LeaseServer) or 0) > 0 then
            _G.FarmKc_Api_LeaseKeep(_G.Mod_FarmKc_LeaseMode, _G.Mod_FarmKc_LeaseServer, false, nil)
        end
    end)

    pcall(function()
        -- [MOD FEATURE]: FARM KC - gui kem CA HANG DOI de giu khoa cho cac
        -- viec dang xep hang, khong de may khac cuop trong luc cho toi luot.
        local hd = _G.Mod_FarmKc_HangDoi
        if hd and #hd > 0 and _G.FarmKc_Api_JobHeartbeatHangDoi then
            local banSao = {}
            for k, v in ipairs(hd) do banSao[k] = v end
            _G.FarmKc_Api_JobHeartbeatHangDoi(ma, tonumber(stt) or 0,
                trangThai or "RUNNING", banSao, nil)
        else
            _G.FarmKc_Api_JobHeartbeat(ma, tonumber(stt) or 0, trangThai or "RUNNING", nil)
        end
    end)
end

-- Quay lai dung cach cu: bo danh sach web, sinh email theo tien to
_G.Mod_FarmKc_DungAccTuFile = function()
    _G.Mod_FarmKc_WebAccounts = nil
    pcall(function() if _G.BuildBotAccounts then _G.BuildBotAccounts() end end)
end

-- 3) Acc Lv50 xin mã mời (ký: email + serverId + deviceId)
_G.FarmKc_Api_ClaimCode = function(info, createdBy, onDone)
    local ts = FarmKc_Now()
    local body = {
        email = info.email, password = info.password,
        serverId = info.serverId, serverName = info.serverName,
        roleId = info.roleId, roleName = info.roleName, level = info.level,
        deviceId = info.deviceId, createdBy = createdBy, ts = ts,
        sign = FarmKc_Sign({ info.email, info.serverId, info.deviceId }, ts),
    }
    FarmKc_PostJson(_G.FarmKc_Config.Api.ClaimCode, body, function(ok, obj, raw, err)
        if not ok or obj == nil then
            if onDone then pcall(onDone, false, nil, err or "Loi goi web") end
            return
        end
        if onDone then pcall(onDone, obj.ok == true, obj, obj.error or obj.reason) end
    end)
end

-- 4) Báo kết quả nhập mã (ký: email + serverId + status)
-- status: SUCCESS | FAILED | ALREADY_USED | NO_CODE
-- =========================================================================
-- [MOD FEATURE]: FARM KC - BAO LOI ACC (KHONG CHAY DUOC TREN SERVER NAY)
-- info   : { email, password, serverId, serverName, farmLevel (50|200) }
-- status : SERVER_FULL
-- Ky     : email + serverId + status
-- =========================================================================
_G.FarmKc_Api_BaoLoiAcc = function(info, status, errorMsg, onDone)
    local ts = FarmKc_Now()
    local createdBy = ""
    pcall(function()
        if _G.Mod_FarmKc_GetWebUsername then createdBy = _G.Mod_FarmKc_GetWebUsername() or "" end
    end)
    local body = {
        email = info.email, password = info.password or "",
        serverId = info.serverId, serverName = info.serverName or "",
        farmLevel = info.farmLevel or 50,
        status = status, errorMsg = errorMsg or "",
        createdBy = createdBy, ts = ts,
        sign = FarmKc_Sign({ info.email, info.serverId, status }, ts),
    }
    FarmKc_PostJson(_G.FarmKc_Config.Api.AccountError, body, function(ok, obj, raw, err)
        if onDone then pcall(onDone, ok and obj ~= nil and obj.ok == true, obj, err or (obj and obj.error)) end
    end)
end

_G.FarmKc_Api_ReportResult = function(info, status, errorMsg, createdBy, onDone)
    local ts = FarmKc_Now()
    local body = {
        email = info.email, serverId = info.serverId,
        serverName = info.serverName, roleId = info.roleId,
        roleName = info.roleName, level = info.level,
        inviteCode = info.code or "",
        status = status, errorMsg = errorMsg or "",
        createdBy = createdBy, ts = ts,
        sign = FarmKc_Sign({ info.email, info.serverId, status }, ts),
    }
    FarmKc_PostJson(_G.FarmKc_Config.Api.ReportResult, body, function(ok, obj, raw, err)
        if onDone then pcall(onDone, ok and obj ~= nil and obj.ok == true, obj, err or (obj and obj.error)) end
    end)
end
-- #########################################################################


-- #########################################################################
-- [MOD FEATURE]: FARM KC - THU THAP THONG TIN & LUONG ACC LV200 (NGUOI MOI)
-- Mo ta: 3 ham phuc vu che do "LV200 & FARM MA MOI":
--          _G.Mod_FarmInvite_CollectInfo()              - gom moi thong tin
--          _G.Mod_FarmInvite_WaitVerifyData(sec, cb)    - cho goi 1029
--          _G.RunInviterStep(onDone)                    - luong day du
-- Da kiem chung tren game that 2026-11-17/18 (T1, T1b, T2, T3c).
-- NGUYEN TAC: onDone() LUON duoc goi dung 1 lan, du loi gi xay ra
--             -> bot KHONG BAO GIO ket o 1 acc.
-- #########################################################################

-- ===== Thu thap thong tin =====
local function Mod_FarmInvite_CollectInfo()
    local info = {
        email = "", password = "", serverId = 0, serverName = "",
        roleId = "", roleName = "", level = 0,
        code = "", num = 0, isCode = false,
        unboundGold = 0, unboundDiamond = 0, goldVoucher = 0, deviceId = "",
        canGenCode = false, hasVerifyData = false, inGame = false,
    }

    pcall(function()
        local acc = _G.GetCurrentAccount and _G.GetCurrentAccount()
        if acc then
            info.email = tostring(acc.account or "")
            info.password = tostring(acc.password or "")
        end
    end)

    -- roleId la int64 RAT LON: PHAI tostring thang, KHONG tonumber/%.0f (se lam tron)
    pcall(function()
        local meData = _G.ViewData and _G.ViewData.meData
        local me = _G.RoleManager and _G.RoleManager.me
        info.inGame = (meData ~= nil) or (me ~= nil)
        local rid = (meData and meData.id) or (me and me.id)
        if rid ~= nil then info.roleId = (string.gsub(tostring(rid), "%.0*$", "")) end
        info.roleName = tostring((meData and meData.name) or (me and me.name) or "")
        info.level = tonumber((meData and meData.level) or (me and me.level) or 0) or 0
    end)

    pcall(function()
        if _G.GetActualCurrentServerInfo then
            local sId, sName = _G.GetActualCurrentServerInfo()
            info.serverId = tonumber(sId) or 0
            info.serverName = tostring(sName or "")
        end
    end)
    if info.serverId == 0 then
        pcall(function()
            local LD = _G.LoginData
            if LD then
                info.serverId = tonumber(LD.serverId) or 0
                if LD.GetServerName then info.serverName = tostring(LD.GetServerName() or "") end
            end
        end)
    end

    pcall(function()
        local coins = _G.BagInfoData and _G.BagInfoData.CoinInfos
        if coins then
            info.unboundGold = tonumber(coins[_G.FarmKc_Config.CoinUnboundGold] or 0) or 0
            info.unboundDiamond = tonumber(coins[_G.FarmKc_Config.CoinUnboundDiamond] or 0) or 0

        end
    end)

    -- =====================================================================
    -- [MOD FEATURE]: DOC SO KIM PHIEU (vật phẩm trong túi, KHÔNG phải tiền tệ)
    -- Thử lần lượt nhiều cách vì cấu trúc túi có thể khác nhau giữa các bản.
    -- =====================================================================
    pcall(function()
        local maKP = _G.FarmKc_Config.ItemGoldVoucher or 1000250
        local tong = 0
        -- Cách 1: hàm tra cứu sẵn có của game
        pcall(function()
            if _G.BagInfoData and _G.BagInfoData.GetItemByConfigID then
                local it = _G.BagInfoData.GetItemByConfigID(maKP)
                if it then tong = tonumber(it.count or it.num or it.number or 0) or 0 end
            end
        end)
        -- Cách 2: quét túi, cộng dồn mọi ô cùng mã
        if tong == 0 then
            pcall(function()
                local bag = _G.BagInfoData and _G.BagInfoData.TotalItems
                if bag then
                    for _, it in pairs(bag) do
                        local cid = tonumber(it.configId or it.cfgId or it.itemId or 0) or 0
                        if cid == maKP then
                            tong = tong + (tonumber(it.count or it.num or it.number or 0) or 0)
                        end
                    end
                end
            end)
        end
        -- Cách 3: dự phòng, lỡ bản nào đó lại để ở bảng tiền tệ
        if tong == 0 then
            pcall(function()
                local c = _G.BagInfoData and _G.BagInfoData.CoinInfos
                if c then tong = tonumber(c[maKP] or 0) or 0 end
            end)
        end
        info.goldVoucher = tong
    end)

    -- So goi kim cuong vua mua trong luot nay (web dung de tinh trang thai DONE)
    info.packBought = tonumber(_G.FarmKc_SoGoiVuaMua) or 0

    pcall(function()
        local mgr = _G.QuickFind and _G.QuickFind:GetTask_EarlyGoldManager()
        local vd = mgr and mgr.GetVerifyData and mgr:GetVerifyData()
        if vd then
            info.hasVerifyData = true
            info.code = tostring(vd.code or "")
            info.num = tonumber(vd.num or 0) or 0
            info.isCode = (vd.isCode == true)
        end
    end)

    pcall(function()
        local func = _G.ClientTable.cfg_Function_functionManager:TryGetValue(5100001, "id")
        if func and _G.ConditionManager and _G.ConditionManager.Check4D then
            info.canGenCode = (_G.ConditionManager.Check4D(func.condition) == true)
        end
    end)

    pcall(function()
        info.deviceId = tostring(CS.UnityEngine.SystemInfo.deviceUniqueIdentifier or "")
    end)

    return info
end
_G.Mod_FarmInvite_CollectInfo = Mod_FarmInvite_CollectInfo

-- ===== Cho du lieu ma moi (server tu day goi 1029 khi vao game) =====
-- BAT BUOC Timer.StartLoop: Timer.Start KHONG chay (kiem chung T1).
local function Mod_FarmInvite_WaitVerifyData(maxSec, onDone)
    maxSec = tonumber(maxSec) or 10
    local finished, ticks = false, 0
    local maxTicks = math.max(1, math.floor(maxSec))

    local function finish(ok)
        if finished then return end
        finished = true
        if onDone then pcall(onDone, ok, Mod_FarmInvite_CollectInfo()) end
    end

    local first = Mod_FarmInvite_CollectInfo()
    if first.hasVerifyData then finish(true); return end
    if not (_G.Timer and _G.Timer.StartLoop) then finish(false); return end

    local timerObj
    timerObj = _G.Timer.StartLoop(1.0, maxTicks, function()
        if finished then return end
        ticks = ticks + 1
        if Mod_FarmInvite_CollectInfo().hasVerifyData then
            if timerObj and timerObj.Stop then pcall(function() timerObj:Stop() end) end
            finish(true)
        elseif ticks >= maxTicks then
            if timerObj and timerObj.Stop then pcall(function() timerObj:Stop() end) end
            finish(false)
        end
    end)
end
_G.Mod_FarmInvite_WaitVerifyData = Mod_FarmInvite_WaitVerifyData

-- ===== Cho tao ma xong (poll den khi co code) =====
local function Mod_FarmInvite_WaitCode(maxSec, onDone)
    maxSec = tonumber(maxSec) or 10
    local finished, ticks = false, 0
    local maxTicks = math.max(1, math.floor(maxSec))

    local function finish(ok, info)
        if finished then return end
        finished = true
        if onDone then pcall(onDone, ok, info or Mod_FarmInvite_CollectInfo()) end
    end

    if not (_G.Timer and _G.Timer.StartLoop) then finish(false); return end
    local timerObj
    timerObj = _G.Timer.StartLoop(1.0, maxTicks, function()
        if finished then return end
        ticks = ticks + 1
        local cur = Mod_FarmInvite_CollectInfo()
        if cur.code ~= nil and cur.code ~= "" then
            if timerObj and timerObj.Stop then pcall(function() timerObj:Stop() end) end
            finish(true, cur)
        elseif ticks >= maxTicks then
            if timerObj and timerObj.Stop then pcall(function() timerObj:Stop() end) end
            finish(false, cur)
        end
    end)
end
_G.Mod_FarmInvite_WaitCode = Mod_FarmInvite_WaitCode

-- ===== Ghi log rieng cua FARM KC (chi khi bat Debug) =====
local function FarmKc_Log(msg)
    pcall(function()
        if _G.Log then _G.Log("[FARM KC] " .. tostring(msg), true) end
    end)
end
_G.FarmKc_Log = FarmKc_Log

-- ===== Hang doi gui bu khi mat mang =====
local function FarmKc_QueuePending(payloadJson)
    pcall(function()
        local path = CS.UnityEngine.Application.persistentDataPath .. "/farm_invite_pending.txt"
        CS.System.IO.File.AppendAllText(path, tostring(payloadJson) .. "\r\n", CS.System.Text.Encoding.UTF8)
    end)
end
_G.FarmKc_QueuePending = FarmKc_QueuePending


-- #########################################################################
-- [MOD FEATURE]: FARM KC - TU DONG NHAN THUONG MOC MOI BAN BE (KIM PHIEU)
-- Nguon nghien cuu: InviteReward_ItemTemplate.lua + Task_EarlyGoldData.lua
--   Danh sach moc : cfg_Global_globalManager:TryGetValue(68000001).effect
--                   tach "#" -> cfg_Gift_giftManager:TryGetValue(id)
--   Moc 6600001 can 1 nguoi · 6600002 can 3 · 6600003 can 5
--   Da nhan chua  : QuickFind:GetTask_EarlyGoldManager():GetRefreshCountFun(gift)
--   Nhan          : networkRequest.ReqGetGift({ gift.id })
-- LUU Y: KHONG doi trang thai sang DONE - giu nguyen COMPLETE (USER chot).
-- onDone(soMocDaNhan) LUON duoc goi dung 1 lan.
-- #########################################################################

-- So nguoi moi can co cho tung moc
local FARMKC_MOC_CAN_MOI = { [6600001] = 1, [6600002] = 3, [6600003] = 5 }

-- Doc danh sach moc thuong tu cau hinh game
local function FarmKc_DocDanhSachMoc()
    local ds = {}
    pcall(function()
        local g = _G.ClientTable.cfg_Global_globalManager:TryGetValue(68000001)
        if not g or not g.effect then return end
        for v in string.gmatch(tostring(g.effect), "[^#]+") do
            local gift = _G.ClientTable.cfg_Gift_giftManager:TryGetValue(tonumber(v))
            if gift then table.insert(ds, gift) end
        end
    end)
    return ds
end
_G.FarmKc_DocDanhSachMoc = FarmKc_DocDanhSachMoc

-- Liet ke cac moc DU DIEU KIEN va CHUA NHAN
local function FarmKc_LocMocCoTheNhan(soNguoiMoi)
    local ketQua = {}
    local mgr = nil
    pcall(function() mgr = _G.QuickFind:GetTask_EarlyGoldManager() end)
    if not mgr then return ketQua end

    for _, gift in ipairs(FarmKc_DocDanhSachMoc()) do
        local id = tonumber(gift.id)
        local can = FARMKC_MOC_CAN_MOI[id]
        if can == nil then can = 0 end

        local daNhan = false
        pcall(function()
            if mgr.GetRefreshCountFun then daNhan = (mgr:GetRefreshCountFun(gift) == true) end
        end)

        if (soNguoiMoi >= can) and (not daNhan) then
            table.insert(ketQua, gift)
        end
    end
    return ketQua
end
_G.FarmKc_LocMocCoTheNhan = FarmKc_LocMocCoTheNhan

-- =========================================================================
-- Nhan toan bo moc du dieu kien. Gui lan luot, cach nhau 1.5s.
-- onDone(soMocDaNhan)
-- =========================================================================
_G.FarmKc_NhanThuongMoc = function(soNguoiMoi, onDone)
    local xong = false
    local function ketThuc(soMoc)
        if xong then return end
        xong = true
        if onDone then pcall(onDone, soMoc or 0) end
    end

    local cfg = _G.FarmKc_Config
    if cfg and cfg.AutoClaimGift == false then
        ketThuc(0); return
    end

    soNguoiMoi = tonumber(soNguoiMoi) or 0
    local ds = FarmKc_LocMocCoTheNhan(soNguoiMoi)

    if #ds == 0 then
        ketThuc(0); return
    end

    if _G.FarmKc_Log then
        _G.FarmKc_Log(string.format("Co %d moc thuong du dieu kien (da moi %d nguoi) -> nhan", #ds, soNguoiMoi))
    end

    -- Luoi an toan: toi da 20s cho ca qua trinh nhan
    pcall(function()
        if _G.Timer and _G.Timer.StartLoop then
            local n, t = 0, nil
            t = _G.Timer.StartLoop(1.0, 20, function()
                n = n + 1
                if xong then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                elseif n >= 20 then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                    ketThuc(0)
                end
            end)
        end
    end)

    local i, soNhan = 0, 0
    local function guiTiep()
        if xong then return end
        i = i + 1
        if i > #ds then
            if _G.FarmKc_Log then
                _G.FarmKc_Log(string.format("Da gui nhan %d moc thuong", soNhan))
            end
            ketThuc(soNhan)
            return
        end

        local gift = ds[i]
        local ok = pcall(function() _G.networkRequest.ReqGetGift({ gift.id }) end)
        if ok then soNhan = soNhan + 1 end
        if _G.FarmKc_Log then
            _G.FarmKc_Log(string.format("  ReqGetGift(%s) -> %s", tostring(gift.id), tostring(ok)))
        end

        -- cho 1.5s roi gui moc tiep theo
        if not (_G.Timer and _G.Timer.StartLoop) then ketThuc(soNhan); return end
        local n, t = 0, nil
        t = _G.Timer.StartLoop(0.5, 4, function()
            n = n + 1
            if n >= 3 then
                if t and t.Stop then pcall(function() t:Stop() end) end
                guiTiep()
            end
        end)
    end

    guiTiep()
end

-- #########################################################################
-- [MOD FEATURE]: FARM KC - LUONG ACC LV200 (INVITER)
-- Goi tu Main.lua trong OnAccountReachLevelGoal, TRUOC khi chuyen acc.
-- onDone() LUON duoc goi dung 1 lan -> bot khong bao gio ket.
-- #########################################################################
_G.RunInviterStep = function(onDone)
    local finished = false
    local function done(ketQua)
        if finished then return end
        finished = true
        if ketQua then FarmKc_Log(ketQua) end
        if onDone then pcall(onDone) end
    end

    -- Khong o che do LV200 -> bo qua ngay
    if _G.Mod_Farm_InviteMode ~= "LV200" then done(nil); return end

    local ready, lyDo = _G.FarmKc_IsReady()
    if not ready then done("Bo qua: " .. tostring(lyDo)); return end

    local webUser = ""
    pcall(function()
        if _G.Mod_FarmKc_GetWebUsername then webUser = _G.Mod_FarmKc_GetWebUsername() end
    end)
    if webUser == "" then done("Bo qua: chua nhap USER WEB"); return end

    -- [MOD FEATURE]: FARM KC - gui bu hang doi cu (neu co), chay song song
    -- KHONG cho ket qua -> khong lam cham luong farm.
    pcall(function()
        if _G.FarmKc_GuiBuPending then _G.FarmKc_GuiBuPending(nil) end
    end)

    -- Don popup dang chan (neu co) truoc khi bat dau
    pcall(function()
        if _G.FarmKc_DonPopup then _G.FarmKc_DonPopup() end
    end)

    -- Reset bo dem goi vua mua (chi tinh trong luot nay)
    _G.FarmKc_SoGoiVuaMua = 0

    local cfg = _G.FarmKc_Config

    -- Luoi an toan: du co ket o dau cung thoat sau 45s
    pcall(function()
        if _G.Timer and _G.Timer.StartLoop then
            local n = 0
            local t
            t = _G.Timer.StartLoop(1.0, 130, function()
                n = n + 1
                if finished then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                elseif n >= 130 then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                    done("Qua han tong the 130s -> chuyen acc")
                end
            end)
        end
    end)

    -- Buoc cuoi: gui bao cao len web
    -- (goi sau khi da nhan thuong -> so Kim Phieu gui len la so MOI NHAT)
    local function guiBaoCao(info)
        _G.FarmKc_Api_ReportInviter(info, webUser, function(ok, obj, err)
            if ok then
                local tt = (obj and obj.status) or "?"
                done(string.format("Da bao cao: ma=%s | so nguoi moi=%s | trang thai=%s",
                    tostring(info.code), tostring(info.num), tostring(tt)))
            else
                -- Loi mang -> luu lai gui bu, VAN chuyen acc
                FarmKc_QueuePending(_G.FarmKc_ToJson({
                    loai = "inviter_report", email = info.email, password = info.password,
                    serverId = info.serverId, serverName = info.serverName,
                    roleId = info.roleId, roleName = info.roleName, level = info.level,
                    inviteCode = info.code, gameInviteNum = info.num,
                    unboundGold = info.unboundGold, unboundDiamond = info.unboundDiamond,
                    goldVoucher = info.goldVoucher or 0,
                    packBought = info.packBought or 0,
                    createdBy = webUser,
                }))
                -- [MOD FEATURE]: FARM KC - in RO username gui len va loi DAY DU.
                -- Bo doc JSON don gian cat chuoi o dau nhay escape nen loi web
                -- hien ra cut ngun ("Username web \\"), khong du de chan doan.
                if _G.FarmKc_Nhat then
                    _G.FarmKc_Nhat(string.format(
                        "!!! [BAO CAO THAT BAI] createdBy gui len = [%s] | loi = %s",
                        tostring(webUser), tostring(err)))
                end
                done("Loi gui bao cao (" .. tostring(err) .. ") -> da luu cho gui bu")
            end
        end)
    end

    -- =====================================================================
    -- [MOD FEATURE]: NHAN THUONG MOC MOI BAN BE ROI MOI BAO CAO
    -- Mô tả: đủ mốc nào thì nhận mốc đó, chờ 1.5s cho server cập nhật số
    --        tiền, rồi ĐỌC LẠI thông tin để số Kim Phiếu gửi lên là mới nhất.
    --        Trạng thái acc KHÔNG đổi sang DONE - vẫn để COMPLETE.
    -- =====================================================================
    -- Buoc phu: nhan vat pham trong thu (goi mua bang Kim Phieu tra ve qua thu),
    -- xong moi doc lai thong tin -> so lieu bao len web la MOI NHAT.
    local function nhanThuRoiBaoCao()
        if not _G.FarmKc_NhanThu then
            guiBaoCao(Mod_FarmInvite_CollectInfo())
            return
        end
        _G.FarmKc_NhanThu(true, function(ok, soThu)
            if soThu and soThu > 0 and _G.FarmKc_Log then
                _G.FarmKc_Log(string.format("Da nhan %d thu nap", soThu))
            end
            -- cho 1.5s cho vat pham vao tui roi doc lai
            if not (_G.Timer and _G.Timer.StartLoop) then
                guiBaoCao(Mod_FarmInvite_CollectInfo()); return
            end
            local n, t = 0, nil
            t = _G.Timer.StartLoop(0.5, 6, function()
                n = n + 1
                if n >= 3 then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                    local moi = Mod_FarmInvite_CollectInfo()
                    if _G.FarmKc_Log then
                        _G.FarmKc_Log(string.format("Sau khi nhan thu: KC=%s | Kim Phieu=%s",
                            tostring(moi.unboundDiamond), tostring(moi.goldVoucher)))
                    end
                    guiBaoCao(moi)
                end
            end)
        end)
    end

    -- Buoc giua: mua goi bang Kim Phieu (vat pham ve qua THU)
    local function muaGoiRoiNhanThu()
        local c = _G.FarmKc_Config
        if not (c and c.AutoBuyPack and _G.FarmKc_MuaGoiNhieuLan) then
            nhanThuRoiBaoCao(); return
        end
        _G.FarmKc_MuaGoiNhieuLan(c.PackPriceVoucher, c.PackCode, c.PackMaxBuy or 1,
            function(soLan)
                -- Nho lai so goi vua mua de bao len web (quyet dinh trang thai DONE)
                _G.FarmKc_SoGoiVuaMua = tonumber(soLan) or 0
                if _G.FarmKc_Log then
                    _G.FarmKc_Log("Da mua " .. tostring(soLan) .. " goi bang Kim Phieu")
                end
                -- cho 1.5s cho thu ve roi nhan thu
                if not (_G.Timer and _G.Timer.StartLoop) then nhanThuRoiBaoCao(); return end
                local n, t = 0, nil
                t = _G.Timer.StartLoop(0.5, 6, function()
                    n = n + 1
                    if n >= 3 then
                        if t and t.Stop then pcall(function() t:Stop() end) end
                        nhanThuRoiBaoCao()
                    end
                end)
            end)
    end

    local function nhanThuongRoiBaoCao(info)
        if not _G.FarmKc_NhanThuongMoc then muaGoiRoiNhanThu(); return end

        _G.FarmKc_NhanThuongMoc(info.num, function(soMoc)
            if soMoc == nil or soMoc == 0 then
                muaGoiRoiNhanThu()   -- khong nhan moc nao -> van thu mua + kiem tra thu
                return
            end
            -- Cho server cong tien roi sang buoc nhan thu
            if not (_G.Timer and _G.Timer.StartLoop) then muaGoiRoiNhanThu(); return end
            local n, t = 0, nil
            t = _G.Timer.StartLoop(0.5, 6, function()
                n = n + 1
                if n >= 4 then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                    if _G.FarmKc_Log then
                        _G.FarmKc_Log(string.format("Da nhan %d moc thuong", soMoc))
                    end
                    muaGoiRoiNhanThu()
                end
            end)
        end)
    end

    -- Buoc 1: cho du lieu ma moi
    Mod_FarmInvite_WaitVerifyData(cfg.WaitVerifyData, function(coDuLieu, info)
        if not coDuLieu then
            done("Khong nhan duoc du lieu ma moi sau " .. tostring(cfg.WaitVerifyData) .. "s -> chuyen acc")
            return
        end

        -- Da co ma roi -> nhan thuong moc (neu du) roi bao cao
        if info.code ~= nil and info.code ~= "" then
            nhanThuongRoiBaoCao(info)
            return
        end

        -- Chua co ma + chua du dieu kien Lv200 -> khong tao duoc
        if not info.canGenCode then
            done("Chua du dieu kien tao ma (can Lv200) -> chuyen acc")
            return
        end

        -- Buoc 2: bam [Tao ma]
        FarmKc_Log("Chua co ma -> gui ReqRoleCode()")
        local okGui = pcall(function() _G.networkRequest.ReqRoleCode() end)
        if not okGui then done("Goi ReqRoleCode that bai -> chuyen acc"); return end

        Mod_FarmInvite_WaitCode(cfg.WaitGenCode, function(coMa, info2)
            if not coMa then
                done("Tao ma qua han " .. tostring(cfg.WaitGenCode) .. "s -> chuyen acc")
                return
            end
            FarmKc_Log("Da tao duoc ma: " .. tostring(info2.code))
            nhanThuongRoiBaoCao(info2)
        end)
    end)
end
-- #########################################################################


-- #########################################################################
-- [MOD FEATURE]: FARM KC - LUONG ACC LV50 (INVITEE - NGUOI DUOC MOI)
-- Goi tu Main.lua trong OnAccountReachLevelGoal, TRUOC khi chuyen acc.
-- Luong:
--   1. Cho du lieu ma moi
--   2. isCode == true  -> acc da nhap ma tu truoc -> bao ALREADY_USED
--   3. Xin ma tu web   -> het ma -> ghi NO_CODE
--   4. Gai bay bat popup loi + gui ReqRoleVerifyCode(ma)
--   5. Theo doi isCode moi giay (toi da 10s):
--        isCode false->true  = THANH CONG
--        bat duoc popup loi  = THAT BAI + noi dung loi
--        het gio             = THAT BAI (qua han)
--   6. Bao ket qua -> GO BAY -> chuyen acc
-- onDone() LUON duoc goi dung 1 lan. Bay LUON duoc go du loi gi.
-- #########################################################################

-- Gai bay bat popup "Nhac nho" cua game (UIManager.Show -> args.textContent)
local function FarmKc_HookPopup(onPopup)
    local restore = {}
    pcall(function()
        local UM = _G.UIManager
        if UM and UM.Show then
            local origShow = UM.Show
            UM.Show = function(uiId, args, ...)
                pcall(function()
                    if type(args) == "table" and (args.textContent or args.title) then
                        if onPopup then pcall(onPopup, tostring(args.textContent or args.title or "")) end
                    end
                end)
                return origShow(uiId, args, ...)
            end
            table.insert(restore, function() UM.Show = origShow end)
        end
    end)
    -- Bat them thong bao noi (phong truong hop game bao bang FloatingTip)
    for _, uName in ipairs({ "FloatingTipUtility", "FloatingWordUtility" }) do
        pcall(function()
            local U = _G[uName]
            if U and U.QuickMsg then
                local orig = U.QuickMsg
                U.QuickMsg = function(msg, ...)
                    pcall(function()
                        if onPopup then pcall(onPopup, tostring(msg or "")) end
                    end)
                    return orig(msg, ...)
                end
                table.insert(restore, function() U.QuickMsg = orig end)
            end
        end)
    end
    return function()
        for _, fn in ipairs(restore) do pcall(fn) end
    end
end
_G.FarmKc_HookPopup = FarmKc_HookPopup

_G.RunInviteeStep = function(onDone)
    local finished = false
    local goBay = nil          -- ham go bay, luon duoc goi khi ket thuc

    local function done(ketQua)
        if finished then return end
        finished = true
        if goBay then pcall(goBay); goBay = nil end   -- GO BAY trong MOI truong hop
        if ketQua and _G.FarmKc_Log then _G.FarmKc_Log(ketQua) end
        if onDone then pcall(onDone) end
    end

    if _G.Mod_Farm_InviteMode ~= "LV50" then done(nil); return end

    local ready, lyDo = _G.FarmKc_IsReady()
    if not ready then done("Bo qua: " .. tostring(lyDo)); return end

    local webUser = ""
    pcall(function()
        if _G.Mod_FarmKc_GetWebUsername then webUser = _G.Mod_FarmKc_GetWebUsername() end
    end)
    if webUser == "" then done("Bo qua: chua nhap USER WEB"); return end

    -- [MOD FEATURE]: FARM KC - gui bu hang doi cu (neu co), chay song song
    -- KHONG cho ket qua -> khong lam cham luong farm.
    pcall(function()
        if _G.FarmKc_GuiBuPending then _G.FarmKc_GuiBuPending(nil) end
    end)

    -- Don popup dang chan (neu co) truoc khi bat dau
    pcall(function()
        if _G.FarmKc_DonPopup then _G.FarmKc_DonPopup() end
    end)

    local cfg = _G.FarmKc_Config

    -- Luoi an toan tong the 60s
    pcall(function()
        if _G.Timer and _G.Timer.StartLoop then
            local n, t = 0, nil
            t = _G.Timer.StartLoop(1.0, 60, function()
                n = n + 1
                if finished then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                elseif n >= 60 then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                    done("Qua han tong the 60s -> chuyen acc")
                end
            end)
        end
    end)

    -- Gui ket qua len web roi chuyen acc
    local function baoKetQua(info, trangThai, loi, ghiChu)
        _G.FarmKc_Api_ReportResult(info, trangThai, loi, webUser, function(ok, obj, err)
            if ok then
                done(string.format("%s | da bao web", tostring(ghiChu or trangThai)))
            else
                _G.FarmKc_QueuePending(_G.FarmKc_ToJson({
                    loai = "invite_result", email = info.email, serverId = info.serverId,
                    serverName = info.serverName, roleId = info.roleId,
                    roleName = info.roleName, level = info.level,
                    inviteCode = info.code or "",
                    status = trangThai, errorMsg = loi or "", createdBy = webUser,
                }))
                done(string.format("%s | loi bao web (%s) -> da luu cho gui bu",
                    tostring(ghiChu or trangThai), tostring(err)))
            end
        end)
    end

    -- Buoc 1: cho du lieu ma moi
    _G.Mod_FarmInvite_WaitVerifyData(cfg.WaitVerifyData, function(coDuLieu, info)
        if not coDuLieu then
            done("Khong nhan duoc du lieu ma moi sau " .. tostring(cfg.WaitVerifyData) .. "s -> chuyen acc")
            return
        end

        -- Buoc 2: acc nay da tung nhap ma roi
        if info.isCode == true then
            baoKetQua(info, "ALREADY_USED", nil, "Acc da nhap ma tu truoc")
            return
        end

        -- Buoc 3: xin ma tu web
        _G.FarmKc_Api_ClaimCode(info, webUser, function(okXin, obj, loiXin)
            if not okXin then
                -- Het ma cung server
                if obj and obj.reason == "NO_CODE" then
                    done("Khong con ma moi cung server -> chuyen acc, vong sau thu lai")
                else
                    done("Loi xin ma (" .. tostring(loiXin) .. ") -> chuyen acc")
                end
                return
            end

            -- Web bao acc nay da xong tu truoc
            if obj and obj.alreadySuccess == true then
                done("Web bao acc nay da nhap ma truoc do -> chuyen acc")
                return
            end

            local maMoi = obj and obj.inviteCode
            if maMoi == nil or maMoi == "" then
                done("Web khong tra ve ma -> chuyen acc")
                return
            end

            -- Buoc 4: gai bay bat popup loi roi gui [Xac minh]
            local loiPopup = nil
            goBay = FarmKc_HookPopup(function(noiDung)
                if noiDung and noiDung ~= "" then
                    -- chi quan tam thong bao lien quan ma moi
                    if string.find(noiDung, "mã mời") or string.find(noiDung, "Mã mời")
                       or string.find(noiDung, "đã dùng") or string.find(noiDung, "lỗi") then
                        loiPopup = noiDung
                    end
                end
            end)

            if _G.FarmKc_Log then _G.FarmKc_Log("Nhap ma moi: " .. tostring(maMoi)) end
            local okGui = pcall(function() _G.networkRequest.ReqRoleVerifyCode(maMoi) end)
            if not okGui then
                baoKetQua(info, "FAILED", "Goi ReqRoleVerifyCode that bai", "Loi goi tin")
                return
            end

            -- Buoc 5: theo doi isCode moi giay
            local soGiay = tonumber(cfg.WaitVerifyResult) or 10
            local ticks, tObj = 0, nil
            local xong = false
            local function ketThucTheoDoi(trangThai, loi, ghiChu)
                if xong then return end
                xong = true
                if tObj and tObj.Stop then pcall(function() tObj:Stop() end) end
                local moi = _G.Mod_FarmInvite_CollectInfo()
                moi.code = maMoi      -- ghi lai ma da nhap de bao len web
                baoKetQua(moi, trangThai, loi, ghiChu)
            end

            if not (_G.Timer and _G.Timer.StartLoop) then
                ketThucTheoDoi("FAILED", "Khong co Timer", "Thieu Timer")
                return
            end

            tObj = _G.Timer.StartLoop(1.0, soGiay, function()
                if xong or finished then return end
                ticks = ticks + 1
                local cur = _G.Mod_FarmInvite_CollectInfo()
                -- popup bao loi co the chan luong -> don sau khi da doc trang thai
                if ticks >= 3 then
                    pcall(function()
                        if _G.FarmKc_DonPopup then _G.FarmKc_DonPopup() end
                    end)
                end

                if cur.isCode == true then
                    ketThucTheoDoi("SUCCESS", nil, "NHAP MA THANH CONG: " .. tostring(maMoi))
                elseif loiPopup ~= nil then
                    ketThucTheoDoi("FAILED", loiPopup, "Game bao loi khi nhap ma")
                elseif ticks >= soGiay then
                    ketThucTheoDoi("FAILED", "Qua han " .. tostring(soGiay) .. "s khong thay isCode doi",
                        "Khong xac nhan duoc ket qua")
                end
            end)
        end)
    end)
end
-- #########################################################################


-- #########################################################################
-- [MOD FEATURE]: FARM KC - QUAY VONG KHI HET DANH SACH ACC (A2)
-- Mo ta: Het acc thi NGHI <LoopRestMinutes> phut roi quay lai acc dau tien,
--        thay vi dung han. Tat quay vong (LoopWhenDone = false) -> dung nhu cu.
--        Dung Timer.StartLoop (Timer.Start khong chay trong mod).
-- Tra ve: true  = da hen gio quay vong, KHONG duoc goi StopAutoFarmBot
--         false = khong quay vong, cu dung nhu cu
-- #########################################################################
_G.FarmKc_HenQuayVong = function(tongSoAcc, mucTieuLv)
    local cfg = _G.FarmKc_Config
    if not cfg or cfg.LoopWhenDone ~= true then return false end
    -- [MOD FEATURE]: dang chay mot PHIEN khach tu dat -> xong la dung han,
    -- khong quay vong lai chinh nhung acc vua cay.
    if (tonumber(_G.Mod_FarmKc_SoAccPhien) or 0) > 0 then
        if _G.FarmKc_Nhat then
            _G.FarmKc_Nhat(">>> [FARM KC] Xong phien khach dat -> DUNG, khong quay vong <<<")
        end
        return false
    end

    -- =====================================================================
    -- [MOD FEATURE]: CHONG QUAY VONG VO TAN
    -- Mô tả: nếu cả danh sách acc chạy xong QUÁ NHANH (acc đã vượt target
    --        level nên vào game là xong ngay), quay vòng sẽ lặp vô tận:
    --        đăng nhập -> xong ngay -> quay vòng -> đăng nhập...
    --        Quá 3 vòng liên tiếp đều nhanh dưới 3 phút -> DỪNG HẲN.
    -- =====================================================================
    local gioHienTai = os.time()
    if _G.FarmKc_MocBatDauVong == nil then
        _G.FarmKc_MocBatDauVong = gioHienTai
        _G.FarmKc_SoVongNhanh = 0
    else
        local keoDai = gioHienTai - _G.FarmKc_MocBatDauVong
        if keoDai < 180 then
            _G.FarmKc_SoVongNhanh = (_G.FarmKc_SoVongNhanh or 0) + 1
        else
            _G.FarmKc_SoVongNhanh = 0
        end
        _G.FarmKc_MocBatDauVong = gioHienTai
    end

    if (_G.FarmKc_SoVongNhanh or 0) >= 3 then
        _G.FarmKc_SoVongNhanh = 0
        _G.FarmKc_MocBatDauVong = nil
        if _G.Log then
            _G.Log(">>> [FARM KC] 3 VONG LIEN TIEP XONG QUA NHANH - DUNG HAN <<<", true)
            _G.Log(">>> Co the cac acc da vuot muc tieu level, khong con gi de farm <<<", true)
        end
        if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
            _G.FloatingWordUtility.QuickMsg("Da dung quay vong: cac acc deu xong ngay, khong con gi de farm")
        end
        return false   -- tra false -> bot dung han nhu cu
    end

    -- Dang trong phien cho quay vong roi thi khong hen chong len
    if _G.FarmKc_DangChoQuayVong then return true end

    local soPhut = tonumber(cfg.LoopRestMinutes) or 10
    if soPhut < 0 then soPhut = 0 end

    _G.FarmKc_DangChoQuayVong = true
    if _G.FarmKc_Nhat then
        _G.FarmKc_Nhat(string.format(">>> [FARM KC] XONG CA DAN ACC - NGHI %d PHUT ROI QUAY VONG <<<", soPhut))
    end

    local function batDauLai()
        _G.FarmKc_DangChoQuayVong = false
        if _G.FarmKc_HuyQuayVongTimer then
            pcall(function() _G.FarmKc_HuyQuayVongTimer:Stop() end)
            _G.FarmKc_HuyQuayVongTimer = nil
        end

        -- Quay lai acc dau tien
        _G.CurrentAccountIndex = 1
        pcall(function()
            CS.UnityEngine.PlayerPrefs.SetInt("Mod_Farm_CurAccIndex", 1)
            CS.UnityEngine.PlayerPrefs.Save()
        end)
        _G.CurrentRoleIndex = 1
        _G.TargetRoleIndex = 1
        _G.HasCreatedRoleForTarget = false
        _G.IsRoleCreating = false
        _G.Bot_IsInGameWorld = false
        _G.IsSwitchingAccount = false

        -- [MOD FEATURE]: FARM KC - tranh thu gui bu hang doi truoc khi chay tiep
        pcall(function()
            if _G.FarmKc_GuiBuPending then _G.FarmKc_GuiBuPending(nil) end
        end)

        if _G.FarmKc_Nhat then
            _G.FarmKc_Nhat(">>> [FARM KC] HET NGHI - QUAY VONG LAI TU ACC 1 <<<")
        end
        if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
            _G.FloatingWordUtility.QuickMsg("QUAY VONG: bat dau lai tu acc 1")
        end

        -- Dang nhap acc dau tien
        pcall(function()
            if _G.LoginCurrentSelectedAccount then
                _G.LoginCurrentSelectedAccount()
            else
                if _G.ForceLogoutToLogin then _G.ForceLogoutToLogin() end
                local n2, t2 = 0, nil
                t2 = _G.Timer.StartLoop(1.0, 3, function()
                    n2 = n2 + 1
                    if n2 >= 3 then
                        if t2 and t2.Stop then pcall(function() t2:Stop() end) end
                        if _G.DismissBlockers then pcall(_G.DismissBlockers) end
                        if _G.StartFullLoginProcess then pcall(_G.StartFullLoginProcess) end
                    end
                end)
            end
        end)
    end

    if _G.Log then
        _G.Log(string.format(">>> [FARM KC] XONG %d ACC (muc tieu Lv%s) - NGHI %d PHUT ROI QUAY VONG <<<",
            tonumber(tongSoAcc) or 0, tostring(mucTieuLv), soPhut), true)
    end
    if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
        _G.FloatingWordUtility.QuickMsg(string.format("Het acc - nghi %d phut roi quay vong lai tu dau", soPhut))
    end

    -- Nghi 0 phut -> quay lai ngay
    if soPhut == 0 then
        batDauLai()
        return true
    end

    -- Dem nguoc tung phut (StartLoop, KHONG dung Timer.Start)
    local conLai = soPhut
    local t
    t = _G.Timer.StartLoop(60.0, soPhut + 1, function()
        -- Nguoi dung bam dung bot trong luc nghi -> huy quay vong
        if _G.Bot_Running == false and _G.FarmKc_DangChoQuayVong then
            _G.FarmKc_DangChoQuayVong = false
            if t and t.Stop then pcall(function() t:Stop() end) end
            if _G.Log then _G.Log(">>> [FARM KC] Bot da dung - huy quay vong <<<", true) end
            return
        end
        conLai = conLai - 1
        if conLai <= 0 then
            if t and t.Stop then pcall(function() t:Stop() end) end
            batDauLai()
        elseif _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
            _G.FloatingWordUtility.QuickMsg(string.format("Quay vong sau %d phut nua...", conLai))
        end
    end)
    _G.FarmKc_HuyQuayVongTimer = t
    return true
end

-- Huy quay vong (goi khi nguoi dung bam dung bot)
_G.FarmKc_HuyQuayVong = function()
    -- reset bo dem chong lap khi nguoi dung bam dung (phien moi)
    _G.FarmKc_SoVongNhanh = 0
    _G.FarmKc_MocBatDauVong = nil
    if _G.FarmKc_HuyQuayVongTimer then
        pcall(function() _G.FarmKc_HuyQuayVongTimer:Stop() end)
        _G.FarmKc_HuyQuayVongTimer = nil
    end
    _G.FarmKc_DangChoQuayVong = false
end


-- #########################################################################
-- [MOD FEATURE]: FARM KC - GUI BU DU LIEU KHI MAT MANG (A3)
-- Mo ta: Khi goi web that bai, du lieu duoc ghi vao
--          persistentDataPath/farm_invite_pending.txt  (moi dong 1 ban ghi JSON)
--        Ham nay doc lai file do va gui len web, gui duoc dong nao thi bo dong
--        do ra khoi file. Gui lan luot, KHONG lam nghen luong farm.
-- Goi o 2 thoi diem: truoc khi bao cao acc moi, va sau khi quay vong.
-- #########################################################################

local PENDING_FILE = "/farm_invite_pending.txt"

local function FarmKc_DuongDanPending()
    local p = ""
    pcall(function() p = CS.UnityEngine.Application.persistentDataPath .. PENDING_FILE end)
    return p
end

-- Doc toan bo dong trong file cho
local function FarmKc_DocPending()
    local ds = {}
    pcall(function()
        local path = FarmKc_DuongDanPending()
        if path == "" then return end
        if not CS.System.IO.File.Exists(path) then return end
        local noiDung = CS.System.IO.File.ReadAllText(path, CS.System.Text.Encoding.UTF8)
        if noiDung == nil or noiDung == "" then return end
        for dong in string.gmatch(tostring(noiDung), "[^\r\n]+") do
            if dong ~= "" and string.find(dong, "{", 1, true) then
                table.insert(ds, dong)
            end
        end
    end)
    return ds
end

-- Ghi de lai file cho bang danh sach moi (rong = xoa sach)
local function FarmKc_GhiPending(ds)
    pcall(function()
        local path = FarmKc_DuongDanPending()
        if path == "" then return end
        if ds == nil or #ds == 0 then
            if CS.System.IO.File.Exists(path) then
                CS.System.IO.File.WriteAllText(path, "", CS.System.Text.Encoding.UTF8)
            end
            return
        end
        CS.System.IO.File.WriteAllText(path, table.concat(ds, "\r\n") .. "\r\n", CS.System.Text.Encoding.UTF8)
    end)
end

-- Lay 1 truong chuoi trong dong JSON
local function FarmKc_LayTruong(json, ten)
    local v = string.match(json, '"' .. ten .. '"%s*:%s*"(.-)"')
    if v ~= nil then return v end
    local n = string.match(json, '"' .. ten .. '"%s*:%s*(%-?%d+)')
    return n
end

-- =========================================================================
-- Gui bu toan bo hang doi. onDone(soGuiDuoc, soConLai)
-- Gui TUAN TU tung dong, dong nao loi thi giu lai cho lan sau.
-- =========================================================================
_G.FarmKc_GuiBuPending = function(onDone)
    local ready = _G.FarmKc_IsReady and _G.FarmKc_IsReady()
    if not ready then if onDone then pcall(onDone, 0, 0) end; return end

    local ds = FarmKc_DocPending()
    if #ds == 0 then if onDone then pcall(onDone, 0, 0) end; return end

    if _G.FarmKc_Log then
        _G.FarmKc_Log("Hang doi gui bu: " .. tostring(#ds) .. " ban ghi")
    end

    local conLai = {}
    local soGuiDuoc = 0
    local i = 0

    local function tiepTuc()
        i = i + 1
        if i > #ds then
            FarmKc_GhiPending(conLai)
            if _G.FarmKc_Nhat then
                _G.FarmKc_Nhat(string.format(">>> [GUI BU] Xong: %d thanh cong, %d con lai <<<",
                    soGuiDuoc, #conLai))
            end
            if onDone then pcall(onDone, soGuiDuoc, #conLai) end
            return
        end

        local dong = ds[i]
        local loai = FarmKc_LayTruong(dong, "loai")
        local email = FarmKc_LayTruong(dong, "email")
        local serverId = tonumber(FarmKc_LayTruong(dong, "serverId") or 0) or 0
        local createdBy = FarmKc_LayTruong(dong, "createdBy") or ""

        -- Ban ghi hong -> bo luon, khong giu lai
        if email == nil or email == "" or serverId == 0 or createdBy == "" then
            -- [MOD FEATURE]: FARM KC - noi ro ban ghi nao bi vut, keo theo ly do.
            -- Truoc day vut im lang -> hang doi tu trong ma web khong co du lieu,
            -- khong biet la da gui duoc hay da bi bo.
            if _G.FarmKc_Nhat then
                _G.FarmKc_Nhat(string.format(
                    "!!! [GUI BU] VUT ban ghi hong: email=%s server=%s createdBy=%s",
                    tostring(email), tostring(serverId), tostring(createdBy)))
            end
            tiepTuc()
            return
        end

        local function xong(ok)
            if ok then soGuiDuoc = soGuiDuoc + 1 else table.insert(conLai, dong) end
            tiepTuc()
        end

        if loai == "inviter_report" then
            local info = {
                email = email, password = FarmKc_LayTruong(dong, "password") or "",
                serverId = serverId, serverName = FarmKc_LayTruong(dong, "serverName") or "",
                roleId = FarmKc_LayTruong(dong, "roleId") or "",
                roleName = FarmKc_LayTruong(dong, "roleName") or "",
                level = tonumber(FarmKc_LayTruong(dong, "level") or 0) or 0,
                code = FarmKc_LayTruong(dong, "inviteCode") or "",
                num = tonumber(FarmKc_LayTruong(dong, "gameInviteNum") or 0) or 0,
                unboundGold = tonumber(FarmKc_LayTruong(dong, "unboundGold") or 0) or 0,
                unboundDiamond = tonumber(FarmKc_LayTruong(dong, "unboundDiamond") or 0) or 0,
                goldVoucher = tonumber(FarmKc_LayTruong(dong, "goldVoucher") or 0) or 0,
                packBought = tonumber(FarmKc_LayTruong(dong, "packBought") or 0) or 0,
            }
            _G.FarmKc_Api_ReportInviter(info, createdBy, function(ok) xong(ok) end)

        elseif loai == "invite_result" then
            local info = {
                email = email, serverId = serverId,
                serverName = FarmKc_LayTruong(dong, "serverName") or "",
                roleId = FarmKc_LayTruong(dong, "roleId") or "",
                roleName = FarmKc_LayTruong(dong, "roleName") or "",
                level = tonumber(FarmKc_LayTruong(dong, "level") or 0) or 0,
                code = FarmKc_LayTruong(dong, "inviteCode") or "",
            }
            local tt = FarmKc_LayTruong(dong, "status") or "FAILED"
            local loi = FarmKc_LayTruong(dong, "errorMsg") or ""
            _G.FarmKc_Api_ReportResult(info, tt, loi, createdBy, function(ok) xong(ok) end)

        else
            -- [MOD FEATURE]: FARM KC - truoc day VUT IM LANG o day.
            -- Hang doi tu nhien trong ma web khong co du lieu -> khong ai biet
            -- ban ghi da di dau. Nay ghi ro loai doc duoc va dau dong du lieu.
            if _G.FarmKc_Nhat then
                _G.FarmKc_Nhat(string.format(
                    "!!! [GUI BU] VUT: khong nhan ra loai=[%s] | dong=%s",
                    tostring(loai), string.sub(tostring(dong), 1, 160)))
            end
            tiepTuc()
        end
    end

    tiepTuc()
end

-- Dem so ban ghi dang cho (de hien thi / kiem tra)
_G.FarmKc_DemPending = function()
    return #FarmKc_DocPending()
end


-- #########################################################################
-- [MOD FEATURE]: FARM KC - NHAN VAT PHAM TRONG THU
-- Mo ta: Mua goi bang Kim Phieu xong, vat pham KHONG vao thang tui ma nam
--        trong THU - phai bam [Nhan] moi co.
-- Nguon: Mail_MailUI.lua - nut "Nhan tat ca" goi:
--          NetManager.Send(MailMessage.ReqGetMailItems)   -- khong tham so
--        nut [Nhan] tung thu goi:
--          NetManager.Send(MailMessage.ReqGetMailItems, { mailIds={id}, delete=... })
-- #########################################################################

-- Lay danh sach thu hien co
_G.FarmKc_DanhSachThu = function()
    local ds = {}
    pcall(function()
        if _G.MailData and _G.MailData.TotalMail then
            for _, v in pairs(_G.MailData.TotalMail) do
                table.insert(ds, v)
            end
        end
    end)
    return ds
end

-- Yeu cau server gui danh sach thu (goi truoc khi nhan)
_G.FarmKc_TaiDanhSachThu = function()
    local ok = pcall(function()
        if _G.networkRequest and _G.networkRequest.ReqGetMailList then
            _G.networkRequest.ReqGetMailList()
        elseif _G.NetManager and _G.MailMessage then
            _G.NetManager.Send(_G.MailMessage.ReqGetMailList)
        end
    end)
    return ok
end

-- =========================================================================
-- [MOD FEATURE]: NHAN VAT PHAM TRONG THU
-- Ma trang thai thu (EMailStateType):
--   1 = chua doc, CO vat pham      3 = da doc, CHUA nhan
--   2 = chua doc, khong vat pham   4 = da nhan xong
-- Thu NAP co rechargeId ~= 0 (vd thu "Nap Moc 25K VND" -> rechargeId=100001),
-- moi thu khac deu = 0 -> dung de loc cho chinh xac.
--
-- chiThuNap = true  -> CHI nhan thu nap (mac dinh, an toan)
--             false -> nhan TAT CA thu con vat pham
-- onDone(ok, soThuDaNhan)
-- =========================================================================
_G.FarmKc_NhanThu = function(chiThuNap, onDone)
    if chiThuNap == nil then chiThuNap = true end
    local xong = false
    local function ketThuc(ok, soThu)
        if xong then return end
        xong = true
        if onDone then pcall(onDone, ok, soThu or 0) end
    end

    -- Buoc 1: tai danh sach thu moi nhat
    _G.FarmKc_TaiDanhSachThu()

    if not (_G.Timer and _G.Timer.StartLoop) then ketThuc(false, 0); return end

    -- Buoc 2: cho 1.5s cho danh sach ve roi loc thu can nhan
    local n, t = 0, nil
    t = _G.Timer.StartLoop(0.5, 6, function()
        n = n + 1
        if n < 3 then return end
        if t and t.Stop then pcall(function() t:Stop() end) end

        local dsNhan = {}
        pcall(function()
            for _, m in pairs(_G.FarmKc_DanhSachThu()) do
                local tt = tonumber(m.stateType) or 0
                local rid = tonumber(m.rechargeId) or 0
                -- chi lay thu CON vat pham chua nhan (trang thai 1 hoac 3)
                if tt == 1 or tt == 3 then
                    if (not chiThuNap) or rid ~= 0 then
                        table.insert(dsNhan, m.mailId)
                    end
                end
            end
        end)

        if #dsNhan == 0 then
            if _G.FarmKc_Log then _G.FarmKc_Log("Khong co thu nao can nhan") end
            ketThuc(true, 0)
            return
        end

        if _G.FarmKc_Log then
            _G.FarmKc_Log(string.format("Nhan %d thu%s", #dsNhan, chiThuNap and " (chi thu nap)" or ""))
        end

        local ok = pcall(function()
            _G.NetManager.Send(_G.MailMessage.ReqGetMailItems, {
                mailIds = dsNhan,
                delete = false,
            })
        end)

        -- cho 2s cho server xu ly roi bao xong
        local n2, t2 = 0, nil
        t2 = _G.Timer.StartLoop(0.5, 6, function()
            n2 = n2 + 1
            if n2 < 4 then return end
            if t2 and t2.Stop then pcall(function() t2:Stop() end) end
            ketThuc(ok, #dsNhan)
        end)
    end)
end

-- Giu ten cu cho tuong thich: nhan TAT CA thu con vat pham
_G.FarmKc_NhanTatCaThu = function(onDone)
    _G.FarmKc_NhanThu(false, function(ok, soThu)
        if onDone then pcall(onDone, ok, soThu, 0) end
    end)
end



-- #########################################################################
-- [MOD FEATURE]: FARM KC - DON POPUP CHAN LUONG
-- Mo ta: Popup "Nhac nho" (PromptTipUI) co 2 nut Huy/Xac nhan se CHAN bot.
--        Ham nay bam "Xac nhan" neu popup dang hien, roi goi DismissBlockers
--        de dong cac popup chan khac.
--        Goi TRUOC va SAU moi buoc cua luong FARM KC.
-- #########################################################################
-- =========================================================================
-- [MOD FEATURE]: FARM KC - DOC NOI DUNG POPUP "NHAC NHO" + NHAN DIEN SERVER DAY
-- Popup: "Server hien tai da day, hay den server moi nhat de tao nhan vat"
--   -> acc chua co nhan vat, server khong cho tao nua -> bot treo mai o man
--      chon nhan vat (CreateRole thu lai moi 6s). Gap la phai BO ACC.
-- =========================================================================
_G.FarmKc_NoiDungPopup = function()
    local noiDung = ""
    pcall(function()
        local ui = nil
        if _G.UIManager and _G.UIManager.GetUiByName then
            ui = (_G.UIID and _G.UIID.PromptTipUI and _G.UIManager.GetUiByName(_G.UIID.PromptTipUI))
                or _G.UIManager.GetUiByName("Tip_PromptTipUI")
        end
        if not ui then return end
        if ui.args and ui.args.textContent then
            noiDung = tostring(ui.args.textContent)
        end
        if noiDung == "" and ui.Text_TipContent then
            pcall(function() noiDung = tostring(ui.Text_TipContent:GetText() or "") end)
            if noiDung == "" then
                pcall(function() noiDung = tostring(ui.Text_TipContent.text or "") end)
            end
        end
    end)
    return noiDung
end

_G.FarmKc_LaPopupServerDay = function(noiDung)
    noiDung = tostring(noiDung or "")
    if noiDung == "" then return false end
    local co = function(s) return string.find(noiDung, s, 1, true) ~= nil end
    -- "Server hiện tại đã đầy, hãy đến server mới nhất để tạo nhân vật"
    return (co("đã đầy") or co("da day")) and (co("server mới nhất") or co("tạo nhân vật") or co("tao nhan vat"))
end

-- =========================================================================
-- [MOD FEATURE]: POPUP "SO LUONG NHAN VAT VUOT QUA"
-- Acc da co du nhan vat tren server (thuong la 4) nhung bot van goi lenh TAO
-- -> server tu choi, bot thu lai moi 6s va treo mai o man tao nhan vat.
-- Xu ly: dong popup, quay ve man chon nhan vat va VAO BANG NHAN VAT DA CO.
-- Thu 2 lan khong duoc thi moi bo acc (de khong mat acc con cay duoc).
-- =========================================================================
_G.FarmKc_SoLanThuChonVai = 0

-- Goi khi doi acc / vao duoc game -> bo dem ve 0, tranh acc sau bi tinh don
_G.FarmKc_ResetDemChonVai = function()
    _G.FarmKc_SoLanThuChonVai = 0
end

_G.FarmKc_LaPopupDuNhanVat = function(noiDung)
    noiDung = tostring(noiDung or "")
    if noiDung == "" then return false end
    local co = function(x) return string.find(noiDung, x, 1, true) ~= nil end
    return (co("Số lượng nhân vật") or co("So luong nhan vat"))
        and (co("vượt quá") or co("vuot qua"))
end

_G.FarmKc_XuLyDuNhanVat = function(noiDung)
    _G.FarmKc_SoLanThuChonVai = (_G.FarmKc_SoLanThuChonVai or 0) + 1
    local lan = _G.FarmKc_SoLanThuChonVai

    -- Dong popup lai truoc
    pcall(function()
        if _G.UIManager then
            if _G.UIID and _G.UIID.PromptTipUI then _G.UIManager.Hide(_G.UIID.PromptTipUI) end
            _G.UIManager.Hide("Tip_PromptTipUI")
        end
    end)

    if lan > 2 then
        _G.FarmKc_SoLanThuChonVai = 0
        if _G.FarmKc_Nhat then
            _G.FarmKc_Nhat(">>> [FARM KC] Acc du nhan vat, thu chon 2 lan khong duoc -> BO ACC <<<")
        end
        if _G.FarmKc_XuLyServerDay then
            pcall(_G.FarmKc_XuLyServerDay, "Acc da du nhan vat, khong vao duoc")
        end
        return
    end

    if _G.FarmKc_Nhat then
        _G.FarmKc_Nhat(string.format(
            ">>> [FARM KC] Acc da du nhan vat -> thu vao bang nhan vat co san (lan %d/2) <<<", lan))
    end

    -- Khong tao nua, vao bang nhan vat dau tien
    _G.IsRoleCreating = false
    _G.HasCreatedRoleForTarget = true
    _G.CurrentRoleIndex = 1
    _G.TargetRoleIndex = 1
    pcall(function()
        if _G.Timer and _G.Timer.StartLoop then
            local n, t = 0, nil
            t = _G.Timer.StartLoop(1.0, 3, function()
                n = n + 1
                if n >= 2 then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                    if _G.SelectRoleByIndex then pcall(_G.SelectRoleByIndex, 1) end
                end
            end)
        elseif _G.SelectRoleByIndex then
            pcall(_G.SelectRoleByIndex, 1)
        end
    end)
end

-- Popup dang hien la "server day" -> giao cho Main.lua bo acc. Tra ve true neu da xu ly.
_G.FarmKc_KiemTraServerDay = function()
    local daXuLy = false
    pcall(function()
        if not (_G.FarmKc_PopupDangHien and _G.FarmKc_PopupDangHien()) then return end
        local nd = _G.FarmKc_NoiDungPopup()
        if _G.FarmKc_LaPopupServerDay(nd) and _G.FarmKc_XuLyServerDay then
            _G.FarmKc_XuLyServerDay(nd)
            daXuLy = true
        elseif _G.FarmKc_LaPopupDuNhanVat(nd) then
            -- [MOD FEATURE]: acc da du nhan vat -> vao bang nhan vat co san
            _G.FarmKc_XuLyDuNhanVat(nd)
            daXuLy = true
        end
    end)
    return daXuLy
end

_G.FarmKc_DonPopup = function()
    -- 0. Popup "server day" -> KHONG bam xac nhan roi chay tiep, ma bo acc
    if _G.FarmKc_KiemTraServerDay and _G.FarmKc_KiemTraServerDay() then return end
    -- 1. Bam nut xac nhan tren popup "Nhac nho" neu dang hien
    pcall(function()
        if _G.UIID and _G.UIID.PromptTipUI and _G.UIManager
           and _G.UIManager.IsVisible and _G.UIManager.IsVisible(_G.UIID.PromptTipUI) then
            local promptUI = _G.UIManager.GetUiByName and _G.UIManager.GetUiByName(_G.UIID.PromptTipUI)
            if promptUI then
                local daBam = false
                -- thu bam nut OK / Xac nhan theo nhieu ten goi
                pcall(function()
                    if promptUI.btn_okOnClick and promptUI.btn_ok then
                        promptUI:btn_okOnClick(promptUI.btn_ok)
                        daBam = true
                    end
                end)
                if not daBam then
                    pcall(function()
                        if promptUI.btn_sureOnClick and promptUI.btn_sure then
                            promptUI:btn_sureOnClick(promptUI.btn_sure)
                            daBam = true
                        end
                    end)
                end
                if not daBam then
                    pcall(function() _G.UIManager.Hide(_G.UIID.PromptTipUI) end)
                end
                -- [MOD FEATURE]: ghi RO NOI DUNG popup truoc khi bam xac nhan.
                -- Truoc day chi ghi "Da xu ly popup Nhac nho" -> khong biet
                -- server dang nhac gi (chan dang nhap? tui day? bao tri?).
                local ndPopup = ""
                pcall(function()
                    if _G.FarmKc_NoiDungPopup then ndPopup = _G.FarmKc_NoiDungPopup() end
                end)
                if _G.FarmKc_Nhat then
                    _G.FarmKc_Nhat("[POPUP] " .. (ndPopup ~= "" and ndPopup or "(khong doc duoc noi dung)"))
                end
            end
        end
    end)

    -- 2. Dong cac popup chan khac bang ham san co cua mod
    pcall(function()
        if _G.DismissBlockers then _G.DismissBlockers() end
    end)
end

-- Don popup roi moi chay tiep (cho 0.5s cho UI kip dong)
_G.FarmKc_DonPopupRoiChay = function(tiepTheo)
    _G.FarmKc_DonPopup()
    if not (_G.Timer and _G.Timer.StartLoop) then
        if tiepTheo then pcall(tiepTheo) end
        return
    end
    local n, t = 0, nil
    t = _G.Timer.StartLoop(0.5, 3, function()
        n = n + 1
        if n >= 1 then
            if t and t.Stop then pcall(function() t:Stop() end) end
            if tiepTheo then pcall(tiepTheo) end
        end
    end)
end

-- =========================================================================
-- [MOD FEATURE]: FARM KC - WATCHDOG CHONG TREO VI POPUP CHAN
-- Mo ta: vong lap nen 5s chay suot phien. Neu popup "Nhac nho" (PromptTipUI)
--        hien lien tiep 2 nhip (>=10s) ma khong ai xu ly -> tu bam "Xac nhan".
--        Cho 2 nhip de khong cuop popup ma luong khac dang chu dong xu ly.
--        Chay doc lap moi luong: man dang nhap, chon nhan vat, trong game.
-- =========================================================================
-- [MOD FEATURE]: FARM KC - ghi log VA day xuong file ngay lap tuc.
-- Log() chi ghi vao bo nho, phai SaveOutput() moi xuong output.txt; bot chet
-- truoc moc do thi keo log ve khong thay gi.
_G.FarmKc_Nhat = function(msg)
    pcall(function() if _G.Log then _G.Log(tostring(msg), true) end end)
    pcall(function() SaveOutput() end)
end

_G.FarmKc_PopupDangHien = function()
    local hien = false
    pcall(function()
        if _G.UIManager and _G.UIManager.IsVisible then
            if _G.UIID and _G.UIID.PromptTipUI and _G.UIManager.IsVisible(_G.UIID.PromptTipUI) then
                hien = true
            elseif _G.UIManager.IsVisible("Tip_PromptTipUI") then
                hien = true
            end
        end
    end)
    return hien
end

-- [MOD FEATURE]: FARM KC - NHIP TIM 60s
-- Moi 60 giay ghi mot dong trang thai xuong output.txt. Khi bot "treo",
-- keo log ve se thay no dang ket o trang thai nao, thay vi doan mo.
_G.FarmKc_NhipTimDaChay = _G.FarmKc_NhipTimDaChay or false
_G.FarmKc_BatNhipTim = function()
    if _G.FarmKc_NhipTimDaChay then return end
    if not (_G.Timer and _G.Timer.StartLoop) then return end
    _G.FarmKc_NhipTimDaChay = true
    _G.Timer.StartLoop(60, -1, function()
        pcall(function()
            local lv = 0
            pcall(function()
                local me = _G.RoleManager and _G.RoleManager.me
                lv = tonumber((me and me.level) or (me and me.data and me.data.level) or 0) or 0
            end)
            -- [MOD FEATURE]: FARM KC - CHI GHI KHI TRANG THAI DOI
            -- Ban cu ghi moi 60s ke ca khi khong co gi moi (chi level tang),
            -- lam ngap output.txt va day het cac dong dang doc ra ngoai.
            -- Nay: level KHONG tinh la thay doi; chi ghi khi mot trong cac co
            -- trang thai doi, hoac da qua 10 phut ke tu lan ghi truoc.
            local coTrangThai = string.format("%s|%s|%s|%s|%s|%s|%s|%s",
                tostring(_G.Bot_Running), tostring(_G.Bot_PauseTask),
                tostring(_G.Bot_IsInGameWorld), tostring(_G.CurrentAccountIndex),
                tostring(_G.Mod_Farm_InviteMode), tostring(_G.Mod_Farm_JobCode),
                tostring(_G.FarmKc_DangChoQuayVong), tostring(_G.FarmKc_DangChoSdk))

            local bayGio = os.time()
            local doiTrangThai = (coTrangThai ~= _G.FarmKc_NhipTimCoCu)
            local quaLau = (bayGio - (_G.FarmKc_NhipTimLanCuoi or 0)) >= 600
            if not (doiTrangThai or quaLau) then return end
            _G.FarmKc_NhipTimCoCu = coTrangThai
            _G.FarmKc_NhipTimLanCuoi = bayGio

            local dong = string.format(
                "[NHIP TIM] chay=%s tamdung=%s trongGame=%s acc=%s lv=%s che_do=%s job=%s choQuayVong=%s choSdk=%s popup=%s%s",
                tostring(_G.Bot_Running), tostring(_G.Bot_PauseTask),
                tostring(_G.Bot_IsInGameWorld), tostring(_G.CurrentAccountIndex),
                tostring(lv), tostring(_G.Mod_Farm_InviteMode),
                tostring(_G.Mod_Farm_JobCode),
                tostring(_G.FarmKc_DangChoQuayVong), tostring(_G.FarmKc_DangChoSdk),
                tostring(_G.FarmKc_PopupDangHien and _G.FarmKc_PopupDangHien()),
                doiTrangThai and "" or " (dinh ky 10p)")
            if _G.FarmKc_Nhat then _G.FarmKc_Nhat(dong) end
        end)
    end)
end

_G.FarmKc_WatchdogDaChay = _G.FarmKc_WatchdogDaChay or false
_G.FarmKc_BatWatchdogPopup = function()
    if _G.FarmKc_WatchdogDaChay then return end
    if not (_G.Timer and _G.Timer.StartLoop) then return end
    _G.FarmKc_WatchdogDaChay = true
    pcall(function() if _G.FarmKc_BatNhipTim then _G.FarmKc_BatNhipTim() end end)
    local demLienTiep = 0
    _G.Timer.StartLoop(5, -1, function()
        local ok = pcall(function()
            if not _G.FarmKc_PopupDangHien() then
                demLienTiep = 0
                return
            end
            -- [MOD FEATURE]: server day -> bo acc NGAY, khong cho 10s
            if _G.FarmKc_KiemTraServerDay and _G.FarmKc_KiemTraServerDay() then
                demLienTiep = 0
                return
            end
            demLienTiep = demLienTiep + 1
            if demLienTiep < 2 then return end
            demLienTiep = 0
            if _G.FarmKc_Log then
                _G.FarmKc_Log("[WATCHDOG] Popup Nhac nho treo >10s -> tu bam Xac nhan")
            end
            pcall(function() SaveOutput() end)  -- ghi ngay ra output.txt de keo log ve
            if _G.FarmKc_DonPopup then _G.FarmKc_DonPopup() end
            -- ep an them mot lan phong khi nut khong bam duoc
            pcall(function()
                if _G.UIManager and _G.UIManager.Hide then
                    if _G.UIID and _G.UIID.PromptTipUI then _G.UIManager.Hide(_G.UIID.PromptTipUI) end
                    _G.UIManager.Hide("Tip_PromptTipUI")
                end
            end)
        end)
        if not ok then demLienTiep = 0 end
    end)
end

-- #########################################################################
-- [MOD FEATURE]: FARM KC - MUA GOI BANG KIM PHIEU
-- PHAT HIEN QUAN TRONG (bat goi tin that ngay 2026-11-18):
--   Mua goi KHONG phai lenh nap (nhom 20xxx) ma la DUNG VAT PHAM:
--     msgId 203003 BagPackage.UseItem
--       count        = 25000              (so Kim Phieu tieu)
--       itemId       = <id O KIM PHIEU trong tui>  (KHONG phai ma 1000250)
--       clientParams = { "100001" }       (ma goi dang CHUOI, trung rechargeId trong thu)
--   => networkRequest.ReqUseItem(count, itemId, clientParams)
--
--   Vat pham mua duoc GUI QUA THU -> phai goi FarmKc_NhanThu() sau do.
-- #########################################################################

-- Lay O Kim Phieu trong tui (tra ve bang item, co truong .id la id thuc the)
_G.FarmKc_LayOKimPhieu = function()
    local maKP = (_G.FarmKc_Config and _G.FarmKc_Config.ItemGoldVoucher) or 1000250
    local ket = nil
    -- Cach 1: ham tra cuu san co
    pcall(function()
        if _G.BagInfoData and _G.BagInfoData.GetItemByConfigID then
            ket = _G.BagInfoData.GetItemByConfigID(maKP)
        end
    end)
    -- Cach 2: quet tui
    if ket == nil then
        pcall(function()
            local bag = _G.BagInfoData and _G.BagInfoData.TotalItems
            if bag then
                for _, it in pairs(bag) do
                    local cid = tonumber(it.configId or it.cfgId or it.itemId or 0) or 0
                    if cid == maKP then ket = it break end
                end
            end
        end)
    end
    return ket
end

-- =========================================================================
-- Mua mot goi bang Kim Phieu.
--   giaKimPhieu : so Kim Phieu phai tra (vd 25000)
--   maGoi       : ma goi (vd 100001 cho goi "60 kim cuong / 25K")
--   onDone(ok, lyDo)
-- =========================================================================
_G.FarmKc_MuaGoiBangKimPhieu = function(giaKimPhieu, maGoi, onDone)
    local function ketThuc(ok, lyDo)
        if _G.FarmKc_Log and lyDo then _G.FarmKc_Log("Mua goi: " .. tostring(lyDo)) end
        if onDone then pcall(onDone, ok, lyDo) end
    end

    giaKimPhieu = tonumber(giaKimPhieu) or 0
    maGoi = tonumber(maGoi) or 0
    if giaKimPhieu <= 0 or maGoi <= 0 then
        ketThuc(false, "thieu gia hoac ma goi"); return
    end

    local o = _G.FarmKc_LayOKimPhieu()
    if o == nil then ketThuc(false, "khong tim thay Kim Phieu trong tui"); return end

    local dangCo = tonumber(o.count or o.num or 0) or 0
    if dangCo < giaKimPhieu then
        ketThuc(false, string.format("khong du Kim Phieu (co %d, can %d)", dangCo, giaKimPhieu))
        return
    end

    -- id THUC THE cua o trong tui (khong phai ma vat pham)
    local idO = o.id or o.uid or o.itemUid
    if idO == nil then ketThuc(false, "khong lay duoc id o Kim Phieu"); return end

    -- clientParams phai la mang CHUOI (protobuf yeu cau string), KHONG phai so.
    -- Truyen so se loi: "string expected for field 'clientParams', got number"
    local ok = pcall(function()
        _G.networkRequest.ReqUseItem(giaKimPhieu, idO, { tostring(maGoi) })
    end)

    if not ok then ketThuc(false, "goi ReqUseItem that bai"); return end

    if _G.FarmKc_Log then
        _G.FarmKc_Log(string.format("Da gui lenh mua goi %d (tra %d Kim Phieu, con %d)",
            maGoi, giaKimPhieu, dangCo - giaKimPhieu))
    end

    -- Game co the hien popup "Nhac nho" xac nhan -> tu bam xac nhan, tranh treo bot
    pcall(function()
        if _G.FarmKc_DonPopup then _G.FarmKc_DonPopup() end
    end)

    -- Cho 2s cho server tru tien roi bao xong
    if not (_G.Timer and _G.Timer.StartLoop) then ketThuc(true, "da gui"); return end
    local n, t = 0, nil
    t = _G.Timer.StartLoop(0.5, 6, function()
        n = n + 1
        -- don popup lien tuc trong luc cho, phong game hien cham
        pcall(function()
            if _G.FarmKc_DonPopup then _G.FarmKc_DonPopup() end
        end)
        if n >= 4 then
            if t and t.Stop then pcall(function() t:Stop() end) end
            local sau = _G.FarmKc_LayOKimPhieu()
            local conLai = sau and (tonumber(sau.count or 0) or 0) or 0
            if conLai < dangCo then
                ketThuc(true, string.format("thanh cong (Kim Phieu %d -> %d)", dangCo, conLai))
            else
                ketThuc(false, "Kim Phieu khong giam - co the server tu choi")
            end
        end
    end)
end

-- =========================================================================
-- Mua LAP LAI toi da nhieu lan neu con du Kim Phieu.
-- onDone(soLanMua)
-- =========================================================================
_G.FarmKc_MuaGoiNhieuLan = function(giaKimPhieu, maGoi, soLanToiDa, onDone)
    soLanToiDa = tonumber(soLanToiDa) or 1
    local daMua = 0
    local function tiep()
        if daMua >= soLanToiDa then
            if onDone then pcall(onDone, daMua) end
            return
        end
        _G.FarmKc_MuaGoiBangKimPhieu(giaKimPhieu, maGoi, function(ok)
            if not ok then
                if onDone then pcall(onDone, daMua) end
                return
            end
            daMua = daMua + 1
            -- cho 1s roi mua tiep
            if not (_G.Timer and _G.Timer.StartLoop) then
                if onDone then pcall(onDone, daMua) end
                return
            end
            local n, t = 0, nil
            t = _G.Timer.StartLoop(0.5, 4, function()
                n = n + 1
                if n >= 2 then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                    tiep()
                end
            end)
        end)
    end
    tiep()
end


-- #########################################################################
-- [MOD FEATURE]: FARM KC - BO QUA ACC DA DU 5 NGUOI MOI (B2)
-- Mo ta: O che do LV200, truoc khi dang nhap mot acc thi hoi web xem acc do
--        da COMPLETE/DONE chua. Neu roi -> bo qua luon, khong ton thoi gian
--        dang nhap + vao game + farm.
-- An toan: neu web loi / tat che do / chua bat -> LUON dang nhap binh thuong.
-- Chong lap: bo qua lien tiep qua so acc trong danh sach -> dung bo qua.
-- #########################################################################

-- onKetQua(boQua)  -> true = bo qua acc nay
_G.FarmKc_KiemTraBoQuaAcc = function(email, serverId, onKetQua)
    local function tra(boQua)
        if onKetQua then pcall(onKetQua, boQua == true) end
    end

    -- Chi ap dung cho che do LV200
    if _G.Mod_Farm_InviteMode ~= "LV200" then tra(false); return end

    local cfg = _G.FarmKc_Config
    if not (cfg and cfg.SkipCompletedAcc) then tra(false); return end

    local ready = _G.FarmKc_IsReady and _G.FarmKc_IsReady()
    if not ready then tra(false); return end

    local webUser = ""
    pcall(function()
        if _G.Mod_FarmKc_GetWebUsername then webUser = _G.Mod_FarmKc_GetWebUsername() end
    end)
    if webUser == "" then tra(false); return end

    if email == nil or email == "" or tonumber(serverId or 0) == 0 then tra(false); return end

    -- Luoi an toan: web khong tra loi trong 8s -> cu dang nhap binh thuong
    local daTra = false
    local function traMotLan(boQua)
        if daTra then return end
        daTra = true
        tra(boQua)
    end

    pcall(function()
        if _G.Timer and _G.Timer.StartLoop then
            local n, t = 0, nil
            t = _G.Timer.StartLoop(1.0, 9, function()
                n = n + 1
                if daTra then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                elseif n >= 8 then
                    if t and t.Stop then pcall(function() t:Stop() end) end
                    traMotLan(false)
                end
            end)
        end
    end)

    _G.FarmKc_Api_GetInviter(email, serverId, webUser, function(ok, obj)
        if not ok or obj == nil or obj.exists ~= true then traMotLan(false); return end
        local tt = tostring(obj.status or "")
        -- CHI bo qua acc da HOAN THIEN TOAN BO (DONE = du 5 nguoi + da mua kim cuong).
        -- INVITED (du 5 nguoi nhung CHUA mua) van phai dang nhap de mua not.
        if tt == "DONE" then
            if _G.FarmKc_Log then
                _G.FarmKc_Log(string.format("Acc %s da %s -> BO QUA", tostring(email), tt))
            end
            traMotLan(true)
        else
            traMotLan(false)
        end
    end)
end

local function ToIntArray(bStr, isIncludeLength)
    local len = #bStr
    local n = ((len & 3) == 0) and (len >> 2) or ((len >> 2) + 1)
    local result = {}
    local totalInts = isIncludeLength and (n + 1) or n
    for i = 1, totalInts do result[i] = 0 end
    if isIncludeLength then result[totalInts] = len end
    for i = 1, len do
        local byteVal = string.byte(bStr, i)
        local idx = (i - 1) >> 2
        local shift = ((i - 1) & 3) << 3
        result[idx + 1] = result[idx + 1] | (byteVal << shift)
    end
    return result
end

local function ToByteArray(ints)
    local len = #ints << 2
    local bytes = {}
    for i = 1, len do
        local idx = (i - 1) >> 2
        local shift = ((i - 1) & 3) << 3
        local byteVal = (ints[idx + 1] >> shift) & 255
        table.insert(bytes, string.char(byteVal))
    end
    return table.concat(bytes)
end

local function FixKey(kStr)
    local len = #kStr
    if len == 16 then return kStr end
    local bytes = {}
    for i = 1, 16 do
        if i <= len then
            table.insert(bytes, string.sub(kStr, i, i))
        else
            table.insert(bytes, string.char(0))
        end
    end
    return table.concat(bytes)
end

local function XXTEA_Encrypt(dataStr, keyStr)
    if #dataStr == 0 then return dataStr end
    local v = ToIntArray(dataStr, true)
    local k = ToIntArray(FixKey(keyStr), false)
    local n = #v - 1
    if n < 1 then return dataStr end
    
    local z = v[#v]
    local y = v[1]
    local DELTA = 0x9E3779B9
    local q = 6 + (52 // (#v))
    local sumVal = 0
    local MASK = 0xFFFFFFFF
    
    while q > 0 do
        sumVal = (sumVal + DELTA) & MASK
        local e = (sumVal >> 2) & 3
        for p = 0, n - 1 do
            y = v[p + 2]
            local kIdx = ((p & 3) ~ e) + 1
            local mx = ((( (z >> 5) ~ (y << 2) ) + ( (y >> 3) ~ (z << 4) )) ~ ((sumVal ~ y) + (k[kIdx] ~ z))) & MASK
            v[p + 1] = (v[p + 1] + mx) & MASK
            z = v[p + 1]
        end
        y = v[1]
        local kIdx = ((n & 3) ~ e) + 1
        local mx = ((( (z >> 5) ~ (y << 2) ) + ( (y >> 3) ~ (z << 4) )) ~ ((sumVal ~ y) + (k[kIdx] ~ z))) & MASK
        v[#v] = (v[#v] + mx) & MASK
        z = v[#v]
        q = q - 1
    end
    
    return ToByteArray(v)
end

-- =========================================================================
-- 3. FOV, SPEED HACK & PHẠM VI PHÁT HIỆN ĐỊCH / QUÁI (KILLMONSTERSCOPE = 10 Ô)
-- Mô tả: FOV = 65 mặc định toàn game, Speed = 2.0x chuẩn chống nhân dồn,
--        Phạm vi phát hiện địch / quái KillMonsterScope mặc định = 10 ô (thay vì 8 ô gốc)
--        giúp nhân vật tìm và tiêu diệt quái từ khoảng cách xa hơn rất nhiều, tăng tốc độ farm.
-- =========================================================================
_G.GLOBAL_FOV = 65
_G.GLOBAL_SPEED_MULT = 2.0
_G.GLOBAL_KILL_MONSTER_SCOPE = 10
_G.Mod_CustomAttackRange = 10

local function ApplyFovAndSpeed()
    pcall(function()
        local targetFov = _G.GLOBAL_FOV or 65
        _G.RunSpeedMultiplier = _G.GLOBAL_SPEED_MULT or 2.0

        -- Mặc định thiết lập phạm vi phát hiện quái / địch là 10 ô
        if _G.QiJiHelperData and _G.QiJiHelperData.SettingData then
            local targetScope = _G.GLOBAL_KILL_MONSTER_SCOPE or 10
            if _G.QiJiHelperData.SettingData.KillMonsterScope ~= targetScope then
                _G.QiJiHelperData.SettingData.KillMonsterScope = targetScope
            end
        end

        if CS and CS.UnityEngine and CS.UnityEngine.Camera and CS.UnityEngine.Camera.main then
            CS.UnityEngine.Camera.main.fieldOfView = targetFov
        end

        if _G.MainCamera then
            if _G.MainCamera.camera then
                _G.MainCamera.camera.fieldOfView = targetFov
            end

            if not _G.ModCameraHooked then
                _G.ModCameraHooked = true
                local orig_AttachRole = _G.MainCamera.AttachRole
                _G.MainCamera.AttachRole = function(role)
                    if orig_AttachRole then orig_AttachRole(role) end
                    pcall(function()
                        local fov = _G.GLOBAL_FOV or 65
                        if _G.MainCamera.camera then _G.MainCamera.camera.fieldOfView = fov end
                        if CS and CS.UnityEngine and CS.UnityEngine.Camera and CS.UnityEngine.Camera.main then
                            CS.UnityEngine.Camera.main.fieldOfView = fov
                        end
                    end)
                end

                local orig_Reset = _G.MainCamera.Reset
                _G.MainCamera.Reset = function()
                    if orig_Reset then orig_Reset() end
                    pcall(function()
                        local fov = _G.GLOBAL_FOV or 65
                        if _G.MainCamera.camera then _G.MainCamera.camera.fieldOfView = fov end
                    end)
                end

                local orig_LoginRoleSet = _G.MainCamera.LoginRoleCameraSet
                _G.MainCamera.LoginRoleCameraSet = function()
                    if orig_LoginRoleSet then orig_LoginRoleSet() end
                    pcall(function()
                        local fov = _G.GLOBAL_FOV or 65
                        if _G.MainCamera.camera then _G.MainCamera.camera.fieldOfView = fov end
                    end)
                end
            end
        end

        if _G.Role then
            if not _G.RawOriginal_Role_SetMoveSpeed then
                _G.RawOriginal_Role_SetMoveSpeed = _G.Role.SetMoveSpeed
            end
            local raw_SetMoveSpeed = _G.RawOriginal_Role_SetMoveSpeed
            _G.Role.SetMoveSpeed = function(self, moveSpeed, isFromMod)
                if self and self.isMe then
                    -- Luôn lấy tốc độ gốc chuẩn từ thuộc tính nhân vật (Chống nhân dồn lũy kế 2.5x * 2.5x...)
                    local base = 5.0
                    if self.GetMoveSpeedByAttribute then
                        local b = self:GetMoveSpeedByAttribute()
                        if b and b > 0 and b <= 10.0 then base = b end
                    elseif self.data and self.data.GetAttribute and _G.EAttributeType and _G.EAttributeType.moveSpeed then
                        local b = self.data:GetAttribute(_G.EAttributeType.moveSpeed) * 0.01
                        if b and b > 0 and b <= 10.0 then base = b end
                    elseif moveSpeed and moveSpeed > 0 and moveSpeed <= 8.0 and not isFromMod then
                        base = moveSpeed
                    end

                    local mult = _G.RunSpeedMultiplier or _G.GLOBAL_SPEED_MULT or 2.0
                    if mult < 1.0 then mult = 1.0 end
                    if mult > 5.0 then mult = 5.0 end

                    local finalSpeed = base * mult
                    raw_SetMoveSpeed(self, finalSpeed)
                else
                    raw_SetMoveSpeed(self, moveSpeed)
                end
            end
        end

        if _G.Me and not _G.Mod_Hooked_Me_ChangePos then
            _G.Mod_Hooked_Me_ChangePos = true
            local old_Me_ChangePos = _G.Me.ChangePos
            _G.Me.ChangePos = function(self, moveType, changeReason, reasonParam)
                if self.isMe and _G.ERoleChangePosReason and changeReason == _G.ERoleChangePosReason.MoveFailed then
                    return
                end
                return old_Me_ChangePos(self, moveType, changeReason, reasonParam)
            end
        end

        local pMe = _G.RoleManager and _G.RoleManager.me
        if pMe and pMe.SetMoveSpeed then
            local baseSpeed = (pMe.GetMoveSpeedByAttribute and pMe:GetMoveSpeedByAttribute()) or 5.0
            pMe:SetMoveSpeed(baseSpeed, true)
        end
    end)
end

-- Timer duy trì liên tục FOV = 65 và KillMonsterScope = 10 không bao giờ bị mất khi đổi map
if not _G.Mod_FOV_TimerStarted then
    _G.Mod_FOV_TimerStarted = true
    pcall(function()
        if _G.Timer and _G.Timer.StartLoopForever then
            _G.Timer.StartLoopForever(0.5, function()
                pcall(function()
                    local targetFov = _G.GLOBAL_FOV or 65
                    local cam = CS.UnityEngine.Camera.main
                    if cam and math.abs(cam.fieldOfView - targetFov) > 0.5 then
                        cam.fieldOfView = targetFov
                    end
                    if _G.MainCamera and _G.MainCamera.camera and math.abs(_G.MainCamera.camera.fieldOfView - targetFov) > 0.5 then
                        _G.MainCamera.camera.fieldOfView = targetFov
                    end

                    -- Duy trì KillMonsterScope = 10 ô
                    if _G.QiJiHelperData and _G.QiJiHelperData.SettingData then
                        local targetScope = _G.GLOBAL_KILL_MONSTER_SCOPE or 10
                        if _G.QiJiHelperData.SettingData.KillMonsterScope ~= targetScope then
                            _G.QiJiHelperData.SettingData.KillMonsterScope = targetScope
                        end
                    end
                end)
            end)
        elseif _G.Timer and _G.Timer.StartLoop then
            _G.Timer.StartLoop(0.5, -1, function()
                pcall(function()
                    local targetFov = _G.GLOBAL_FOV or 65
                    local cam = CS.UnityEngine.Camera.main
                    if cam and math.abs(cam.fieldOfView - targetFov) > 0.5 then
                        cam.fieldOfView = targetFov
                    end
                    if _G.MainCamera and _G.MainCamera.camera and math.abs(_G.MainCamera.camera.fieldOfView - targetFov) > 0.5 then
                        _G.MainCamera.camera.fieldOfView = targetFov
                    end

                    -- Duy trì KillMonsterScope = 10 ô
                    if _G.QiJiHelperData and _G.QiJiHelperData.SettingData then
                        local targetScope = _G.GLOBAL_KILL_MONSTER_SCOPE or 10
                        if _G.QiJiHelperData.SettingData.KillMonsterScope ~= targetScope then
                            _G.QiJiHelperData.SettingData.KillMonsterScope = targetScope
                        end
                    end
                end)
            end)
        end
    end)
end

-- =========================================================================
-- 4. HOOK TỰ ĐỘNG NHẶT TỨC THÌ KHI MỞ RƯƠNG VÀNG (INSTANT BATCH LOOT HOOK)
-- =========================================================================
_G.Mod_GoldenChestBatchIds = _G.Mod_GoldenChestBatchIds or {}
_G.Mod_AutoOpenGoldenChest_Enabled = false
_G.Mod_GoldenChestState = "INIT_CLEAN"
_G.Mod_GoldenChestWaitTime = 0

-- Hook ConditionalMgr để chặn AI tự di chuyển tới vị trí đồ rơi khi đang mở rương
if _G.ConditionalMgr then
    local orig_CanAutoPickUp = _G.ConditionalMgr.CanAutoPickUpDropItem
    _G.ConditionalMgr.CanAutoPickUpDropItem = function(self, itemInfo)
        if _G.Mod_AutoOpenGoldenChest_Enabled then return false end
        if orig_CanAutoPickUp then return orig_CanAutoPickUp(self, itemInfo) end
        return false
    end

    local orig_CanPickUp = _G.ConditionalMgr.CanPickUpDropItem
    _G.ConditionalMgr.CanPickUpDropItem = function(self, itemInfo)
        if _G.Mod_AutoOpenGoldenChest_Enabled then return false end
        if orig_CanPickUp then return orig_CanPickUp(self, itemInfo) end
        return false
    end
end

-- Hook PickupItemNode để chặn hành vi nhặt mặc định làm chậm tiến trình
if _G.PickupItemNode and not _G.Mod_HookedPickupNode then
    _G.Mod_HookedPickupNode = true
    local orig_Visit = _G.PickupItemNode.Visit
    _G.PickupItemNode.Visit = function(self)
        if _G.Mod_AutoOpenGoldenChest_Enabled then
            self.status = (_G.BehaviorStatusEnum and _G.BehaviorStatusEnum.FAILED) or 3
            return
        end
        if orig_Visit then return orig_Visit(self) end
    end
end

-- Hook PickupManager.AddDropSceneCellPos để chụp ID đồ rơi ngay lập tức
pcall(function()
    if _G.PickupManager and not _G.Mod_Hooked_Pickup_Chest then
        _G.Mod_Hooked_Pickup_Chest = true
        local orig_AddDropSceneCellPos = _G.PickupManager.AddDropSceneCellPos
        _G.PickupManager.AddDropSceneCellPos = function(item)
            if orig_AddDropSceneCellPos then orig_AddDropSceneCellPos(item) end
            if not (item and item.data) then return end
            local dropItemData = item.data

            if _G.Mod_AutoOpenGoldenChest_Enabled then
                pcall(function()
                    local objId = dropItemData.id or dropItemData.objId or (dropItemData.item and dropItemData.item.id)
                    if objId then
                        _G.Mod_GoldenChestBatchIds = _G.Mod_GoldenChestBatchIds or {}
                        table.insert(_G.Mod_GoldenChestBatchIds, objId)

                        -- Gửi ngay gói tin nhặt lập tức
                        if _G.PickupManager and _G.PickupManager.ReqPickUpMapItems then
                            _G.PickupManager.ReqPickUpMapItems(_G.Mod_GoldenChestBatchIds)
                        elseif _G.networkRequest and _G.networkRequest.ReqPickUpMapItems then
                            _G.networkRequest.ReqPickUpMapItems(_G.Mod_GoldenChestBatchIds)
                        elseif _G.PickupManager and _G.PickupManager.ReqPickUpMapItem then
                            _G.PickupManager.ReqPickUpMapItem(objId)
                        end
                    end
                end)
            end
        end
    end
end)

-- Hút sạch toàn bộ vật phẩm đang rơi trên mặt đất (Batch Ids + DropItemManager)
local function VacuumAllMapDropItems()
    pcall(function()
        local allIds = {}
        
        -- 1. Lấy từ danh sách BatchIds vừa rơi
        if _G.Mod_GoldenChestBatchIds then
            for _, id in ipairs(_G.Mod_GoldenChestBatchIds) do
                table.insert(allIds, id)
            end
        end

        -- 2. Lấy từ DropItemManager table
        if _G.DropItemManager and _G.DropItemManager.GetDropItemById then
            local _, val = debug.getupvalue(_G.DropItemManager.GetDropItemById, 1)
            if type(val) == "table" then
                for id, dItem in pairs(val) do
                    if id then table.insert(allIds, id) end
                end
            end
        end

        -- 3. Phát gói tin nhặt hàng loạt
        if #allIds > 0 then
            if _G.PickupManager and _G.PickupManager.ReqPickUpMapItems then
                _G.PickupManager.ReqPickUpMapItems(allIds)
            elseif _G.networkRequest and _G.networkRequest.ReqPickUpMapItems then
                _G.networkRequest.ReqPickUpMapItems(allIds)
            end
            for _, id in ipairs(allIds) do
                if _G.PickupManager and _G.PickupManager.ReqPickUpMapItem then
                    _G.PickupManager.ReqPickUpMapItem(id)
                end
            end
        end
    end)
end

-- =========================================================================
-- 5. DỌN DẸP POPUP & LOGOUT RA LOGIN SCENE
-- =========================================================================
-- =========================================================================
-- [MOD FEATURE]: BỘ LỌC & CHẶN GÓI TIN NHẬN THƯỞNG NHIỆM VỤ PHỤC VỤ BUG NỮ HOÀNG BĂNG GIÁ
-- Mô tả:
--   1. Luôn chặn nhận thưởng Nhiệm Vụ Nhánh "Tiêu diệt BOSS Phúc Lợi-Nữ Hoàng Băng Giá" (ID 3103, 20006).
--   2. Chặn nhận thưởng Nhiệm Vụ Chính Tuyến "Cấp đạt 100" (ID 3108) khi chưa hoàn tất bước giảm
--      lượt Boss Phúc Lợi từ 3 về 1 và thoát khỏi phó bản (_G.Bot_AllowClaimTask3108 ~= true).
--   3. Hook chặn trực tiếp tại tầng networkRequest & TaskController để cả Mod lẫn Game Client
--      không bao giờ tự động nộp nhầm 2 nhiệm vụ này.
-- =========================================================================
if _G.Mod_BugQuestActive == nil then
    local savedBug = 1
    pcall(function() savedBug = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_BugQuest", 1) end)
    _G.Mod_BugQuestActive = true
end
if _G.Mod_QueenDelaySec == nil then
    local savedDelay = 20
    pcall(function() savedDelay = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_QueenDelaySec_v2", 20) end)
    _G.Mod_QueenDelaySec = math.max(1, tonumber(savedDelay) or 20)
end

local function IsTaskBlockedFromAutoClaim(taskId, taskObj)
    if not _G.Mod_BugQuestActive then
        return false
    end
    local tId = tonumber(taskId)
    if not tId and taskObj then
        tId = tonumber(taskObj.taskId or (taskObj.GetId and taskObj:GetId()) or taskObj.id)
    end
    if not tId and type(taskId) == "table" then
        tId = tonumber(taskId.taskId or taskId.id or (taskId.GetId and taskId:GetId()))
    end
    if not tId then return false end

    -- 1. Tuyệt đối không bao giờ nhận thưởng Nhiệm Vụ Nhánh Nữ Hoàng Băng Giá (3103 / 20006)
    if (tId == 3103 or tId == 20006) and not _G.Bot_AllowClaimTask3103 then
        return true
    end

    -- 2. Chặn nhận thưởng Nhiệm Vụ Chính Tuyến "Cấp đạt 100" (3108) cho đến khi bước Bug mở khóa
    if (tId == 5024 and not _G.Bot_AllowClaimTask5024) or (tId == 50007 and not _G.Bot_AllowClaimTask50007) then
        return true
    end

    -- 3. Kiểm tra bổ sung qua object nhiệm vụ
    local tObj = taskObj or (_G.TaskData and _G.TaskData.GetTaskById and _G.TaskData.GetTaskById(tId))
    if tObj then
        local tName = tostring((tObj.GetName and tObj:GetName()) or tObj.name or "")
        local tDes = tostring((tObj.GetDes and tObj:GetDes()) or tObj.des or "")
        if ((string.find(tName, "Nữ Hoàng Băng Giá") or string.find(tDes, "Nữ Hoàng Băng Giá")) and not _G.Bot_AllowClaimTask3103) or ((string.find(tName, "Mặc 1 ") or string.find(tDes, "Mặc 1 món Bộ Trang Bị")) and not _G.Bot_AllowClaimTask5024) or ((string.find(tName, "Băng Hậu") or string.find(tDes, "Treo Thưởng Phúc Lợi")) and not _G.Bot_AllowClaimTask50007) then
            return true
        end
    end

    return false
end
_G.IsTaskBlockedFromAutoClaim = IsTaskBlockedFromAutoClaim

local function InstallQueenBugTaskSubmitGuard()
    pcall(function()
        if _G.networkRequest and not _G.networkRequest._modQueenBugGuarded then
            _G.networkRequest._modQueenBugGuarded = true
            local origSubmit = _G.networkRequest.ReqSubmitTask
            if origSubmit then
                _G.networkRequest.ReqSubmitTask = function(taskId, ...)
                    if IsTaskBlockedFromAutoClaim(taskId) then
                        return
                    end
                    if _G.Mod_BugQuestActive and (tonumber(taskId) == 3103 or tonumber(taskId) == 20006 or tonumber(taskId) == 5024) then return end; return origSubmit(taskId, ...)
                end
            end
            local origComplete = _G.networkRequest.ReqCompleteTask
            if origComplete then
                _G.networkRequest.ReqCompleteTask = function(taskId, ...)
                    if IsTaskBlockedFromAutoClaim(taskId) then
                        return
                    end
                    return origComplete(taskId, ...)
                end
            end
        end

        if _G.TaskController and not _G.TaskController._modQueenBugGuarded then
            _G.TaskController._modQueenBugGuarded = true
            local origUISubmit = _G.TaskController.TaskUISubmit
            if origUISubmit then
                _G.TaskController.TaskUISubmit = function(id, taskId, ...)
                    if IsTaskBlockedFromAutoClaim(taskId) then return end
                    if _G.Mod_BugQuestActive and (tonumber(taskId) == 3103 or tonumber(taskId) == 20006 or tonumber(taskId) == 5024) then return end; return origUISubmit(id, taskId, ...)
                end
            end
            local origUIReward = _G.TaskController.TaskUIReward
            if origUIReward then
                _G.TaskController.TaskUIReward = function(id, taskId, ...)
                    if IsTaskBlockedFromAutoClaim(taskId) then return end
                    return origUIReward(id, taskId, ...)
                end
            end
            local origGoComplete = _G.TaskController.GoCompleteTask
            if origGoComplete then
                _G.TaskController.GoCompleteTask = function(task, ...)
                    if IsTaskBlockedFromAutoClaim(nil, task) then return end
                    return origGoComplete(task, ...)
                end
            end
        end
    end)
end
_G.InstallQueenBugTaskSubmitGuard = InstallQueenBugTaskSubmitGuard

DismissBlockers = function()
    InstallQueenBugTaskSubmitGuard()
    pcall(function()
        if LoginData then LoginData.equipmentList = nil end
        if UIManager then
            if UIID and UIID.WaitingUI then UIManager.Hide(UIID.WaitingUI) end
            if UIID and UIID.PromptTipUI then UIManager.Hide(UIID.PromptTipUI) end
            if UIID and UIID.OnHookProfitUI then UIManager.Hide(UIID.OnHookProfitUI) end
            if UIID and UIID.AttributeAddTipsUI then UIManager.Hide(UIID.AttributeAddTipsUI) end
            if UIID and UIID.Role_AttributeUI then UIManager.Hide(UIID.Role_AttributeUI) end
            if UIID and UIID.LoginRoleUI then UIManager.Hide(UIID.LoginRoleUI) end
            if UIID and UIID.LoginCreateRoleUI then UIManager.Hide(UIID.LoginCreateRoleUI) end
            if UIID and UIID.LoginUI then UIManager.Hide(UIID.LoginUI) end
            UIManager.Hide("Login_LoginRoleUI")
            UIManager.Hide("Login_LoginCreateRoleUI")
            UIManager.Hide("Login_LoginUI")
            UIManager.Hide("Attribute_AddTipsUI")
            UIManager.Hide("Role_AttributeUI")
            UIManager.Hide("OnHook_ProfitUI")
            UIManager.Hide("AutoPopUIManager")
            UIManager.Hide("DailySignUI")
            UIManager.Hide("Welfare_WelfareUI")
            -- Đóng sạch popup "Nhận thưởng" to giữa màn hình (Tip_RewardTipUI)
            local rewardTipUI = UIManager.GetUiByName and (UIManager.GetUiByName("Tip_RewardTipUI") or (UIID and UIID.Tip_RewardTipUI and UIManager.GetUiByName(UIID.Tip_RewardTipUI)))
            local isRewardVisible = false
            pcall(function()
                if rewardTipUI then
                    isRewardVisible = (rewardTipUI.visible == true)
                        or (UIManager.IsVisible and (UIManager.IsVisible("Tip_RewardTipUI") or (UIID and UIID.Tip_RewardTipUI and UIManager.IsVisible(UIID.Tip_RewardTipUI))))
                        or (rewardTipUI.root and rewardTipUI.root.gameObject and rewardTipUI.root.gameObject.activeInHierarchy)
                        or (rewardTipUI.Panel_Tip and rewardTipUI.Panel_Tip.gameObject and rewardTipUI.Panel_Tip.gameObject.activeInHierarchy)
                end
            end)
            if rewardTipUI and isRewardVisible then
                pcall(function()
                    if rewardTipUI.CloseTime then rewardTipUI:CloseTime() end
                    if rewardTipUI.Panel_TipOnClick and rewardTipUI.Panel_Tip then
                        rewardTipUI:Panel_TipOnClick(rewardTipUI.Panel_Tip)
                    end
                    if rewardTipUI.root and rewardTipUI.root.gameObject then
                        rewardTipUI.root.gameObject:SetActive(false)
                    end
                end)
            end
            if UIID and UIID.Tip_RewardTipUI then UIManager.Hide(UIID.Tip_RewardTipUI) end
            UIManager.Hide("Tip_RewardTipUI")
            local koreaTipUI = UIManager.GetUiByName and (UIManager.GetUiByName("Tip_KoreaBuyItemTipUI") or (UIID and UIID.Tip_KoreaBuyItemTipUI and UIManager.GetUiByName(UIID.Tip_KoreaBuyItemTipUI)))
            if koreaTipUI then
                pcall(function()
                    if koreaTipUI.CloseTime then koreaTipUI:CloseTime() end
                    if koreaTipUI.btn_okOnClick and koreaTipUI.btn_ok then koreaTipUI:btn_okOnClick(koreaTipUI.btn_ok)
                    elseif koreaTipUI.Panel_TipOnClick and koreaTipUI.Panel_Tip then koreaTipUI:Panel_TipOnClick(koreaTipUI.Panel_Tip) end
                    if koreaTipUI.root and koreaTipUI.root.gameObject then koreaTipUI.root.gameObject:SetActive(false) end
                end)
            end
            if UIID and UIID.Tip_KoreaBuyItemTipUI then UIManager.Hide(UIID.Tip_KoreaBuyItemTipUI) end
            UIManager.Hide("Tip_KoreaBuyItemTipUI")
            if UIID and UIID.ObtainTipUI then UIManager.Hide(UIID.ObtainTipUI) end
            UIManager.Hide("Tip_ObtainTipUI")

            -- =========================================================================
            -- [MOD FEATURE]: TỰ ĐỘNG ĐÓNG TÚI ĐỒ (BAG_3DBAGINFOUI) & CÁC PANEL LÒ RÈN LIÊN QUAN
            -- Mô tả: Khi không thao tác hoặc bot đang auto farm/chạy quest, tự động đóng giao diện
            --        Túi Đồ, Kho, Tiệm, Thu Hồi, Lò Rèn để không che khuất màn hình quan sát.
            -- =========================================================================
            local bagUI = UIManager.GetUiByName and (UIManager.GetUiByName("Bag_3DBagInfoUI") or (UIID and UIID.NewBagInfoUI and UIManager.GetUiByName(UIID.NewBagInfoUI)))
            local isBagVisible = false
            pcall(function()
                if bagUI then
                    isBagVisible = (bagUI.visible == true)
                        or (UIManager.IsVisible and (UIManager.IsVisible("Bag_3DBagInfoUI") or (UIID and UIID.NewBagInfoUI and UIManager.IsVisible(UIID.NewBagInfoUI))))
                        or (bagUI.root and bagUI.root.gameObject and bagUI.root.gameObject.activeInHierarchy)
                end
            end)
            if bagUI and isBagVisible then
                pcall(function()
                    if bagUI.Button_CloseBagOnClick and bagUI.Button_CloseBag then
                        bagUI:Button_CloseBagOnClick(bagUI.Button_CloseBag)
                    elseif bagUI.btn_closeBgOnClick then
                        bagUI:btn_closeBgOnClick()
                    end
                end)
            end

            if UIID and UIID.NewBagInfoUI then UIManager.Hide(UIID.NewBagInfoUI) end
            UIManager.Hide("Bag_3DBagInfoUI")
            if UIID and UIID.AppearBagInfoUI then UIManager.Hide(UIID.AppearBagInfoUI) end
            UIManager.Hide("Bag_AppearBagInfoUI")
            if UIID and UIID.AppearBagLookUI then UIManager.Hide(UIID.AppearBagLookUI) end
            UIManager.Hide("Bag_AppearBagLookUI")
            if UIID and UIID.BagWarehouseUI then UIManager.Hide(UIID.BagWarehouseUI) end
            UIManager.Hide("Bag_WarehouseInfoUI")
            if UIID and UIID.BagSellInfoUI then UIManager.Hide(UIID.BagSellInfoUI) end
            UIManager.Hide("Bag_SellInfoUI")
            if UIID and UIID.BagShopInfoUI then UIManager.Hide(UIID.BagShopInfoUI) end
            UIManager.Hide("Bag_ShopInfoUI")
            if UIID and UIID.Bag_EquipInfoUI then UIManager.Hide(UIID.Bag_EquipInfoUI) end
            UIManager.Hide("Bag_EquipInfoUI")
            if UIID and UIID.Equip_ForgeNavUi then UIManager.Hide(UIID.Equip_ForgeNavUi) end
            UIManager.Hide("Equip_ForgeNavUi")
            if UIID and UIID.Equip_IntensifyUI then UIManager.Hide(UIID.Equip_IntensifyUI) end
            UIManager.Hide("Equip_IntensifyUI")
            if UIID and UIID.Equip_StoneUI then UIManager.Hide(UIID.Equip_StoneUI) end
            UIManager.Hide("Equip_StoneUI")
            if UIID and UIID.Equip_Decompose then UIManager.Hide(UIID.Equip_Decompose) end
            UIManager.Hide("Equip_Decompose")
            if UIID and UIID.Equip_Transfer then UIManager.Hide(UIID.Equip_Transfer) end
            UIManager.Hide("Equip_Transfer")
            if UIID and UIID.Equip_ZhuijiaUI then UIManager.Hide(UIID.Equip_ZhuijiaUI) end
            UIManager.Hide("Equip_ZhuijiaUI")
            if UIID and UIID.Commercialization_FirstActivityUI then UIManager.Hide(UIID.Commercialization_FirstActivityUI) end
            UIManager.Hide("Commercialization_FirstActivityUI")
        end

        -- =========================================================================
        -- [MOD FEATURE]: TỰ ĐỘNG HỒI SINH MIỄN PHÍ CLIENT (ALWAYS ON - BORN POINT / AN TOÀN)
        -- Mô tả: Tự động hồi sinh miễn phí ngay lập tức tại điểm an toàn khi bị quái đánh chết,
        --        dập tắt popup đếm lùi Role_ResurgenceUI để tiếp tục farm mà không bị kẹt.
        -- =========================================================================
        pcall(function()
            local me = _G.RoleManager and _G.RoleManager.me
            if me and (me.isDead or (me.hp and me.hp <= 0)) then
                local nowTime = (CS.UnityEngine.Time and CS.UnityEngine.Time.realtimeSinceStartup) or os.time()
                if not _G.Mod_LastResurrectTime or (nowTime - _G.Mod_LastResurrectTime) >= 1.0 then
                    _G.Mod_LastResurrectTime = nowTime
                    local mapId = 0
                    if _G.SceneData and _G.SceneData.mapId then
                        mapId = _G.SceneData.mapId
                    elseif me.mapId then
                        mapId = me.mapId
                    end

                    local isKS = (mapId == 1077) or
                        (_G.TranScriptData and _G.TranScriptData.IsInRefineKSBattle and _G.TranScriptData.IsInRefineKSBattle())

                    if _G.MeController and _G.RoleReliveType then
                        if isKS then
                            _G.MeController.ReqReqRelive(_G.RoleReliveType.KSBattle)
                        else
                            _G.MeController.ReqReqRelive(_G.RoleReliveType.BornPoint)
                        end
                    end

                    if _G.UIManager and _G.UIManager.Hide and _G.UIID and _G.UIID.Role_ResurgenceUI then
                        _G.UIManager.Hide(_G.UIID.Role_ResurgenceUI)
                    end
                    if _G.UIManager and _G.UIManager.Hide then
                        _G.UIManager.Hide("Role_ResurgenceUI")
                    end
                    _G.Log("-> [HỒI SINH FREE]: Nhân vật bị quái tiêu diệt -> Tự động hồi sinh miễn phí tại điểm an toàn!", true)
                end
            else
                if _G.UIManager and _G.UIManager.IsVisible and _G.UIID and _G.UIID.Role_ResurgenceUI then
                    if _G.UIManager.IsVisible(_G.UIID.Role_ResurgenceUI) then
                        _G.UIManager.Hide(_G.UIID.Role_ResurgenceUI)
                    end
                end
                if _G.UIManager and _G.UIManager.Hide then
                    _G.UIManager.Hide("Role_ResurgenceUI")
                end
            end
        end)

        -- =========================================================================
        -- [MOD FEATURE]: TỰ ĐỘNG NHẬN THƯỞNG / HOÀN THÀNH POPUP TỨC THÌ (<0.05S)
        -- Mô tả: Hook hàm đếm ngược Task_TaskInfoUI và kiểm tra hiển thị qua BaseUI.visible
        -- để nhận thưởng tức thì, hủy bỏ hoàn toàn thời gian chờ 5s mặc định của game!
        -- =========================================================================
        pcall(function()
            if _G.Task_TaskInfoUI and not _G.Task_TaskInfoUI._modAutoHooked then
                _G.Task_TaskInfoUI._modAutoHooked = true
                _G.Task_TaskInfoUI.StartAutoCurTask = function(self, autoTime)
                    if self.countDownTimer then
                        Timer.Stop(self.countDownTimer)
                        self.countDownTimer = nil
                    end
                    self.countDownTimer = Timer.Start(0.05, function()
                        self.countDownTimer = nil
                        pcall(function()
                            local curT = self.args or (_G.TaskController and _G.TaskController.curTask)
                            local s = curT and curT.GetState and curT:GetState()
                            if s == (_G.TaskStateType and _G.TaskStateType.Acceptable or 0) then
                                self:btn_acceptOnClick()
                            elseif IsTaskBlockedFromAutoClaim(nil, curT) then
                                if self.TaskChangeClose then self:TaskChangeClose() end
                                if _G.UIManager and _G.UIID and _G.UIID.TaskInfoUI then _G.UIManager.Hide(_G.UIID.TaskInfoUI) end
                            elseif s == (_G.TaskStateType and _G.TaskStateType.Completed or 2) then
                                if self.btn_rewardOnClick then self:btn_rewardOnClick(self.btn_reward)
                                else self:btn_submitOnClick() end
                            else
                                self:btn_submitOnClick()
                            end
                        end)
                    end)
                end
            end
        end)

        -- 1. Bảng Task_TaskInfoUI (Hội thoại NPC / Trả thưởng nhiệm vụ)
        local taskInfoUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Task_TaskInfoUI") or (_G.UIID and _G.UIID.TaskInfoUI and _G.UIManager.GetUiByName(_G.UIID.TaskInfoUI)))
        local isInfoVisible = false
        pcall(function()
            if taskInfoUI then
                isInfoVisible = (taskInfoUI.visible == true)
                    or (_G.UIManager and _G.UIManager.IsVisible and (_G.UIManager.IsVisible("Task_TaskInfoUI") or (_G.UIID and _G.UIID.TaskInfoUI and _G.UIManager.IsVisible(_G.UIID.TaskInfoUI))))
                    or (taskInfoUI.root and taskInfoUI.root.gameObject and taskInfoUI.root.gameObject.activeInHierarchy)
            end
        end)
        if taskInfoUI and isInfoVisible then
            pcall(function()
                if taskInfoUI.countDownTimer then
                    Timer.Stop(taskInfoUI.countDownTimer)
                    taskInfoUI.countDownTimer = nil
                end
                local curT = taskInfoUI.args or (_G.TaskController and _G.TaskController.curTask)
                local s = curT and curT.GetState and curT:GetState()
                if s == (_G.TaskStateType and _G.TaskStateType.Acceptable or 0) then
                    if taskInfoUI.btn_acceptOnClick then taskInfoUI:btn_acceptOnClick(taskInfoUI.btn_accept) end
                elseif IsTaskBlockedFromAutoClaim(nil, curT) then
                    if taskInfoUI.TaskChangeClose then taskInfoUI:TaskChangeClose() end
                    if _G.UIManager and _G.UIID and _G.UIID.TaskInfoUI then _G.UIManager.Hide(_G.UIID.TaskInfoUI) end
                elseif s == (_G.TaskStateType and _G.TaskStateType.Completed or 2) then
                    if taskInfoUI.btn_rewardOnClick then taskInfoUI:btn_rewardOnClick(taskInfoUI.btn_reward)
                    elseif taskInfoUI.btn_submitOnClick then taskInfoUI:btn_submitOnClick(taskInfoUI.btn_submit) end
                else
                    if taskInfoUI.btn_submitOnClick then taskInfoUI:btn_submitOnClick(taskInfoUI.btn_submit)
                    elseif taskInfoUI.btn_rewardOnClick then taskInfoUI:btn_rewardOnClick(taskInfoUI.btn_reward)
                    elseif taskInfoUI.btn_acceptOnClick then taskInfoUI:btn_acceptOnClick(taskInfoUI.btn_accept) end
                end
            end)
        end

        -- 2. Bảng Task_TransferUI (Nhiệm vụ Chuyển chức / Trả thưởng chuyển chức)
        local transferTaskUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Task_TransferUI") or (_G.UIID and _G.UIID.Task_TransferUI and _G.UIManager.GetUiByName(_G.UIID.Task_TransferUI)))
        local isTransferVisible = false
        pcall(function()
            if transferTaskUI then
                isTransferVisible = (transferTaskUI.visible == true)
                    or (_G.UIManager and _G.UIManager.IsVisible and (_G.UIManager.IsVisible("Task_TransferUI") or (_G.UIID and _G.UIID.Task_TransferUI and _G.UIManager.IsVisible(_G.UIID.Task_TransferUI))))
                    or (transferTaskUI.root and transferTaskUI.root.gameObject and transferTaskUI.root.gameObject.activeInHierarchy)
            end
        end)
        if transferTaskUI and isTransferVisible then
            pcall(function()
                if transferTaskUI.btn_submitOnClick then
                    transferTaskUI:btn_submitOnClick(transferTaskUI.btn_submit)
                end
            end)
        end
        
        -- =========================================================================
        -- [MOD FEATURE]: TỰ ĐỘNG BẤM "MẶC NGAY" KHI RƠI ĐỒ / THƯỞNG NHIỆM VỤ (EQUIP_TIPSUI)
        -- Mô tả: Tự động kích hoạt nút Trang Bị Ngay lập tức, không chờ thời gian đếm ngược
        -- =========================================================================
        local isTipVisible = false
        pcall(function()
            if _G.UIManager and _G.UIManager.IsVisible then
                if (_G.UIID and _G.UIID.EquipTIpsUI and _G.UIManager.IsVisible(_G.UIID.EquipTIpsUI)) or _G.UIManager.IsVisible("Equip_TIpsUI") then
                    isTipVisible = true
                end
            end
        end)
        local tipUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Equip_TIpsUI") or (_G.UIID and _G.UIID.EquipTIpsUI and _G.UIManager.GetUiByName(_G.UIID.EquipTIpsUI)))
        if tipUI and (isTipVisible or (tipUI.root and tipUI.root.activeInHierarchy) or (tipUI.btn_quickequip and not IsObjectNil(tipUI.btn_quickequip) and tipUI.btn_quickequip.gameObject and tipUI.btn_quickequip.gameObject.activeInHierarchy)) then
            pcall(function()
                if tipUI.Btn_quickequip then
                    tipUI:Btn_quickequip()
                elseif tipUI.btn_quickequipOnClick and tipUI.btn_quickequip then
                    tipUI:btn_quickequipOnClick(tipUI.btn_quickequip)
                end
            end)
        end

        -- =========================================================================
        -- [MOD FEATURE]: TỰ ĐỘNG BẤM CHUYỂN CƯỜNG HÓA NHANH (EQUIP_ZHUANYIFASTUI)
        -- Mô tả: Xác nhận kế thừa cường hóa +15 sang trang bị mới ngay lập tức
        -- =========================================================================
        local isTransferVisible = false
        pcall(function()
            if _G.UIManager and _G.UIManager.IsVisible then
                if (_G.UIID and _G.UIID.Equip_ZhuanyiFastUI and _G.UIManager.IsVisible(_G.UIID.Equip_ZhuanyiFastUI)) or _G.UIManager.IsVisible("Equip_ZhuanyiFastUI") then
                    isTransferVisible = true
                end
            end
        end)
        local transferUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Equip_ZhuanyiFastUI") or (_G.UIID and _G.UIID.Equip_ZhuanyiFastUI and _G.UIManager.GetUiByName(_G.UIID.Equip_ZhuanyiFastUI)))
        if transferUI and (isTransferVisible or (transferUI.root and transferUI.root.activeInHierarchy) or (transferUI.btn_confirm and not IsObjectNil(transferUI.btn_confirm) and transferUI.btn_confirm.gameObject and transferUI.btn_confirm.gameObject.activeInHierarchy)) then
            pcall(function()
                if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.id then
                    _G.PlayerPrefs.SetString(tostring(_G.RoleManager.me.id), "noFirst")
                    _G.PlayerPrefs.Save()
                end
                local oldItem = transferUI.oldItem or (_G.ForgeData and _G.ForgeData.EquipTransferMain)
                local newItem = transferUI.newItem or (_G.ForgeData and _G.ForgeData.EquipTransferSecond)
                
                -- =========================================================================
                -- [MOD FEATURE]: KIỂM TRA ĐIỀU KIỆN MẶC CỦA ĐỒ MỚI (CHỐNG CỞI TRUỒNG KHI THIẾU ĐIỂM)
                -- Mô tả: Nếu món đồ mới chưa đủ điểm Sức Mạnh, Thân Pháp, Năng Lượng để mặc ngay,
                --        tuyệt đối không chuyển cường hóa, đóng ngay popup để giữ nguyên đồ cũ trên người!
                -- =========================================================================
                local canWearNewItem = false
                if newItem and _G.RoleEquipUtility and _G.RoleEquipUtility.CheckUseItem then
                    local ok, _ = _G.RoleEquipUtility.CheckUseItem(newItem, (_G.CheckUseItemWay and _G.CheckUseItemWay.NotAddPoint) or 1)
                    if ok == true then
                        canWearNewItem = true
                    end
                end

                if not canWearNewItem then
                    if transferUI.btn_closeBgOnClick then
                        transferUI:btn_closeBgOnClick()
                    elseif _G.UIManager then
                        if _G.UIID and _G.UIID.Equip_ZhuanyiFastUI then _G.UIManager.Hide(_G.UIID.Equip_ZhuanyiFastUI) end
                        _G.UIManager.Hide("Equip_ZhuanyiFastUI")
                    end
                    Log("[Chuyển Cường Hóa] : Hủy kế thừa vì đồ mới chưa đủ điểm tiềm năng để mặc (Bảo vệ đồ cũ)!", false)
                    return
                end

                if oldItem and newItem and oldItem.id and newItem.id and _G.NetManager and _G.EquipMessage then
                    local intensifyMaxLevel, addMaxLevel = 15, 15
                    pcall(function()
                        if _G.MeEquipController and _G.MeEquipController.GetEquipIntensifyAndAddMaxLevel then
                            intensifyMaxLevel, addMaxLevel = _G.MeEquipController.GetEquipIntensifyAndAddMaxLevel(newItem)
                        end
                    end)
                    _G.NetManager.Send(_G.EquipMessage.ReqEquipTransfer, {
                        equipId = newItem.id,
                        traEquipId = oldItem.id,
                        type = { 1, 2, 3 },
                        maxIntensify = intensifyMaxLevel or 15,
                        maxAdditional = addMaxLevel or 15
                    })
                    if transferUI.args and transferUI.args.position then
                        _G.NetManager.Send(_G.EquipMessage.ReqPutOnTheEquip, {
                            position = transferUI.args.position,
                            equipId = newItem.id
                        })
                    end
                end
                if transferUI.btn_confirmOnClick and transferUI.btn_confirm then
                    transferUI:btn_confirmOnClick(transferUI.btn_confirm)
                end
                if transferUI.btn_closeBgOnClick then
                    transferUI:btn_closeBgOnClick()
                elseif _G.UIManager then
                    if _G.UIID and _G.UIID.Equip_ZhuanyiFastUI then _G.UIManager.Hide(_G.UIID.Equip_ZhuanyiFastUI) end
                    _G.UIManager.Hide("Equip_ZhuanyiFastUI")
                end
                Log("[Chuyển Cường Hóa] : Đã tự động gửi gói Chuyển Nhanh thuộc tính & Mặc trang bị mới", true)
                SaveOutput()
            end)
        end
        
        local auctionTipUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Auction_RecommendTIpsUI") or (_G.UIID and _G.UIManager.GetUiByName(_G.UIID.Auction_RecommendTIpsUI)))
        if auctionTipUI and auctionTipUI.btn_quickequip and not IsObjectNil(auctionTipUI.btn_quickequip) and auctionTipUI.btn_quickequip.gameObject.activeInHierarchy then
            pcall(function()
                if auctionTipUI.btn_quickequipOnClick then
                    auctionTipUI:btn_quickequipOnClick(auctionTipUI.btn_quickequip)
                end
            end)
        end

        -- Tự động bấm Mở Ngay phó bản nếu đang trong phó bản
        local curMap = (_G.SceneData and _G.SceneData.mapId) or 0
        local inBC = (curMap >= 1012000 and curMap <= 1012099)
        local inDS = (curMap >= 1010000 and curMap <= 1010099)
        if inBC or inDS or (_G.TranScriptData and _G.TranScriptData.InTranscript) then
            TriggerDungeonSkipWait()
        end

        local transferInfoUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Task_TransferInfoUI") or (_G.UIID and _G.UIManager.GetUiByName(_G.UIID.Task_TransferInfoUI)))
        if transferInfoUI and ((transferInfoUI.root and transferInfoUI.root.activeInHierarchy) or (transferInfoUI.btn_close and transferInfoUI.btn_close.gameObject and transferInfoUI.btn_close.gameObject.activeInHierarchy)) then
            pcall(function()
                if transferInfoUI.btn_closeOnClick then
                    transferInfoUI:btn_closeOnClick(transferInfoUI.btn_close)
                elseif transferInfoUI.btn_closeBgOnClick then
                    transferInfoUI:btn_closeBgOnClick(transferInfoUI.btn_closeBg)
                elseif _G.UIManager and _G.UIID and _G.UIID.Task_TransferInfoUI then
                    _G.UIManager.Hide(_G.UIID.Task_TransferInfoUI)
                end
            end)
        end

        -- Tự động bấm "Dùng ngay" (Skill_TIpsUI & Item_TIpsUI) hoặc đóng để không che màn hình
        local skillTipUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Skill_TIpsUI") or (_G.UIID and _G.UIID.SkillTIpsUI and _G.UIManager.GetUiByName(_G.UIID.SkillTIpsUI)))
        if skillTipUI and ((skillTipUI.visible == true) or (skillTipUI.root and skillTipUI.root.gameObject and skillTipUI.root.gameObject.activeInHierarchy)) then
            pcall(function()
                if skillTipUI.btn_quickeuseOnClick and skillTipUI.btn_quickeuse then
                    skillTipUI:btn_quickeuseOnClick(skillTipUI.btn_quickeuse)
                elseif skillTipUI.btn_closeOnClick and skillTipUI.btn_close then
                    skillTipUI:btn_closeOnClick(skillTipUI.btn_close)
                else
                    _G.UIManager.Hide("Skill_TIpsUI")
                end
            end)
        end

        local itemTipUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Item_TIpsUI") or (_G.UIID and _G.UIID.ItemTipUI and _G.UIManager.GetUiByName(_G.UIID.ItemTipUI)))
        if itemTipUI and ((itemTipUI.visible == true) or (itemTipUI.root and itemTipUI.root.gameObject and itemTipUI.root.gameObject.activeInHierarchy)) then
            pcall(function()
                if itemTipUI.btn_quickeuseOnClick and itemTipUI.btn_quickeuse then
                    itemTipUI:btn_quickeuseOnClick(itemTipUI.btn_quickeuse)
                elseif itemTipUI.btn_quickuseOnClick and itemTipUI.btn_quickuse then
                    itemTipUI:btn_quickuseOnClick(itemTipUI.btn_quickuse)
                elseif itemTipUI.btn_useOnClick and itemTipUI.btn_use then
                    itemTipUI:btn_useOnClick(itemTipUI.btn_use)
                elseif itemTipUI.btn_closeOnClick and itemTipUI.btn_close then
                    itemTipUI:btn_closeOnClick(itemTipUI.btn_close)
                else
                    _G.UIManager.Hide("Item_TIpsUI")
                end
            end)
        end
        if _G.TipData and _G.TipData.CloseItemData and _G.TipShowSort then
            _G.TipData.CloseItemData(_G.TipShowSort.use)
            _G.TipData.CloseItemData(_G.TipShowSort.equip)
            _G.TipData.CloseItemData(_G.TipShowSort.auction)
        end

        if CS and CS.MuInterface and CS.MuInterface.Instance and CS.MuInterface.Instance.HideView then
            CS.MuInterface.Instance:HideView()
        end
        if CS and CS.LauncherUI and CS.LauncherUI.Close then
            CS.LauncherUI.Close()
        end
    end)
end
_G.DismissBlockers = DismissBlockers

-- =========================================================================
-- [MOD FEATURE]: GỠ SẠCH DỮ LIỆU & TRẠNG THÁI NHIỆM VỤ KHI ĐỔI TÀI KHOẢN (CLEAN TASK STATE)
-- Mô tả: Xóa sạch 100% TaskData, TaskManager, AutoTaskManage, HUD Task_TaskUI và các bộ đệm
--        nhiệm vụ của bot trước khi logout / chuyển sang acc mới để chống lag / kẹt quest.
-- =========================================================================
ClearAllTaskDataAndState = function()
    Log("-> [CLEAN TASK]: Đang xóa sạch toàn bộ thông tin nhiệm vụ cũ trước khi đổi tài khoản...", true)
    
    -- 1. Dọn sạch hệ thống TaskData phía Client
    pcall(function()
        if _G.TaskData then
            if _G.TaskData.SwitchRole then _G.TaskData.SwitchRole() end
            if _G.TaskData.Reset then _G.TaskData.Reset() end
            _G.TaskData.AllTasks = {}
            _G.TaskData.mainTasks = {}
            _G.TaskData.branchTasks = {}
            _G.TaskData.rewardsTasks = {}
            _G.TaskData.activeTasks = {}
            _G.TaskData.monsterTasks = {}
            _G.TaskData.starTasks = {}
            _G.TaskData.counterpartTask = {}
            _G.TaskData.skillBooksTasks = {}
            _G.TaskData.periodicalTasks = {}
            _G.TaskData.transferTask = {}
            _G.TaskData.completedTasksCount = {}
            _G.TaskData.allMonsterLevel = {}
            _G.TaskData.allUnionTasks = {}
            _G.TaskData.levelBossTaskId = nil
            _G.TaskData.StarTaskCount = nil
        end
    end)

    -- 2. Dọn sạch TaskManager, AutoTaskManage, DirectTask, LookForTask
    pcall(function()
        if _G.TaskManager then
            if _G.TaskManager.SwitchRole then _G.TaskManager.SwitchRole() end
            if _G.TaskManager.TaskPathStop then _G.TaskManager.TaskPathStop() end
            _G.TaskManager.curTask = nil
            _G.TaskManager.clickTask = nil
        end
        if _G.AutoTaskManage then
            if _G.AutoTaskManage.StopAutoTask then _G.AutoTaskManage.StopAutoTask() end
            if _G.AutoTaskManage.OnReset then _G.AutoTaskManage.OnReset() end
            _G.AutoTaskManage.taskChange = false
            _G.AutoTaskManage.autoTask = false
            _G.AutoTaskManage.curRoleOperate = false
            _G.AutoTaskManage.curAutoTask = nil
            _G.AutoTaskManage.curAutoTaskState = nil
            _G.AutoTaskManage.autoTaskStack = {}
            if _G.AutoTaskManage.RemoveAutoTask then _G.AutoTaskManage.RemoveAutoTask(true) end
        end
        if _G.DirectTask and _G.DirectTask.SwitchRole then _G.DirectTask.SwitchRole() end
        if _G.LookForTask and _G.LookForTask.SwitchRole then _G.LookForTask.SwitchRole() end
        if _G.TaskController then
            if _G.TaskController.OnGamePlayLeave then _G.TaskController.OnGamePlayLeave() end
            _G.TaskController.curTask = nil
        end
    end)

    -- 3. Reset tìm đường và dừng nhân vật
    pcall(function()
        if _G.PathFinderManager and _G.PathFinderManager.pathFinding and _G.PathFinderManager.pathFinding.Reset then
            _G.PathFinderManager.pathFinding.Reset()
        end
        if _G.RoleManager and _G.RoleManager.me then
            if _G.RoleManager.me.StopMove then _G.RoleManager.me:StopMove() end
            if _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
                _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.UnAutoFight)
            end
        end
    end)

    -- 4. Xóa trắng HUD Task_TaskUI và bảng nhiệm vụ LeftTopPanel
    pcall(function()
        local taskUI = _G.UIManager and _G.UIManager.GetUiByName and (_G.UIManager.GetUiByName("Task_TaskUI") or (_G.UIID and _G.UIID.TaskUI and _G.UIManager.GetUiByName(_G.UIID.TaskUI)))
        if taskUI then
            if taskUI.CleanTaskReminder then taskUI:CleanTaskReminder() end
            if taskUI.RemoveTime then taskUI:RemoveTime() end
            if taskUI.RemoveNaviGuideTime then taskUI:RemoveNaviGuideTime() end
            if taskUI.taskItemTemp and taskUI.taskItemTemp.RemoveKTable then
                taskUI.taskItemTemp:RemoveKTable()
            end
        end
        if _G.EventManager and _G.EventManager.Dispatch and _G.Event and _G.Event.Task_Update then
            _G.EventManager.Dispatch(_G.Event.Task_Update, nil)
        end
        if _G.EventManager and _G.EventManager.Dispatch and _G.Event and _G.Event.TaskData_Update then
            _G.EventManager.Dispatch(_G.Event.TaskData_Update, nil)
        end
    end)

    -- 5. Xóa toàn bộ bộ đệm nhiệm vụ & trạng thái của Bot
    _G.Bot_CurrentTaskId = nil
    _G.Bot_LastTaskNavTime = 0
    _G.Bot_TaskRetryCount = 0
    _G.ClaimedTaskCooldown = {}
    _G.BranchTaskCooldown = {}
    _G.ClaimedOpeningGiftsCache = {}
    _G.Bot_LevelMilestonesClaimed = {}
    _G.ClaimedDailyWelfareIds = {}
    _G.Mod_HasPurchasedDailyPackToday = false
    _G.Mod_HasPurchasedExpPotion = false
    _G.Mod_Count180Bought = 0
    _G.Bot_HasDoneEnhanceAfterSnowBug = nil
    _G.Bot_HasEnteredGiftcodes = false
    _G.AutoGiftCodeRunning = false
    _G.Bot_ClaimedCommunityLvl60 = false
    _G.Bot_ClaimedOpenServerPackLvl60 = false
    _G.Bot_ClaimedDiamondPackLvl65 = false
    _G.Bot_ClaimedCommunityLvl100 = false
    _G.Bot_ClaimedUpgradePacksLvl101 = false
    _G.Bot_LastSnowBeetleTeleTime = 0
    _G.Mod_FarmKCActive = false
    if _G.StopFarmKCRoutine then pcall(_G.StopFarmKCRoutine) end
    if _G.UpdateFarmKCBtnUI then pcall(_G.UpdateFarmKCBtnUI) end
    _G.Bot_AllowClaimTask3108 = false
    _G.Bot_AllowClaimTask3103 = false
    _G.Bot_AllowClaimTask5024 = false; _G.Bot_AllowClaimTask50007 = false; _G.Bot_HasAttemptedClaim5024 = false; _G.Bot_HasClaimed50007Once = false; _G.Bot_HasLearnedSoulBarrier100 = false
    _G.Bot_UsedSoulBarrierStone = false
    _G.Bot_BuySoulBarrierCount = 0
    _G.Bot_HasLearnedEvilSpiritLv2_150 = false
    _G.Bot_UsedEvilSpiritLv2Stone = false
    _G.Bot_BuyEvilSpiritLv2Count = 0
    _G.Bot_LastSkillStoneBuyUseTime = 0
    _G.Bot_QueenBugUnavailable = false
    _G.Bot_QueenBugState = "IDLE"
    _G.Bot_QueenBugStateTime = 0
    _G.Bot_NormalQueenKillCount = 0
    _G.Bot_NormalQueenSpotIdx = 1
    _G.Bot_QueenBugActiveBoss = nil
    SaveOutput()
end
_G.ClearAllTaskDataAndState = ClearAllTaskDataAndState

ForceLogoutToLogin = function()
    Log("--- [CLEAN LOGOUT] ĐĂNG XUẤT RA MÀN HÌNH LOGIN ---", true)
    _G.Bot_IsInGameWorld = false
    _G.IsRoleCreating = false
    _G.HasCreatedRoleForTarget = false
    
    -- GỠ SẠCH DỮ LIỆU & TRẠNG THÁI NHIỆM VỤ CŨ TRƯỚC KHI THỰC HIỆN LOGOUT
    ClearAllTaskDataAndState()

    -- Dừng toàn bộ các timer đang chạy
    pcall(function()
        if _G.BotQuestMonitorTimer then Timer.Stop(_G.BotQuestMonitorTimer); _G.BotQuestMonitorTimer = nil end
        if _G.Global30sUpgradeTimer then Timer.Stop(_G.Global30sUpgradeTimer); _G.Global30sUpgradeTimer = nil end
        if _G.Bot_FarmMonitorTimer then Timer.Stop(_G.Bot_FarmMonitorTimer); _G.Bot_FarmMonitorTimer = nil end
        if _G.Mod_InstanceMonitorTimer then Timer.Stop(_G.Mod_InstanceMonitorTimer); _G.Mod_InstanceMonitorTimer = nil end
    end)
    
    DismissBlockers()
    
    -- 1. Gửi ReqLogout chính thức lên Server
    pcall(function()
        if NetManager and NetManager.IsConnect and NetManager.IsConnect() then
            local reason = (_G.ELogoutType and _G.ELogoutType.LogOut) or 5
            NetManager.Send(UserMessage.ReqLogout, { reason = reason })
        end
    end)
    
    -- 2. Dọn Avatar
    pcall(function()
        if _G.gameMgr and _G.gameMgr.GetAvatarManager then
            local avMgr = _G.gameMgr:GetAvatarManager()
            if avMgr and avMgr.RemoveAllAvatar then avMgr:RemoveAllAvatar() end
        end
    end)

    -- 3. Thông báo rời game & đóng socket
    pcall(function()
        if EventManager and EventManager.Dispatch then
            EventManager.Dispatch(Event.GamePlay_Leave)
        end
    end)
    pcall(function()
        if NetManager and NetManager.Close then
            NetManager.Close()
        end
    end)

    -- 4. Ẩn toàn bộ UI
    pcall(function()
        if UIManager then
            UIManager.HideAll()
            if UIID and UIID.LoginCreateRoleUI then UIManager.Hide(UIID.LoginCreateRoleUI) end
            if UIID and UIID.LoginRoleUI then UIManager.Hide(UIID.LoginRoleUI) end
            UIManager.Hide("Login_LoginRoleUI")
            UIManager.Hide("Login_LoginCreateRoleUI")
        end
    end)

    -- 5. Trở về Scene Login
    pcall(function()
        if Scene and Scene.EnterLogin then
            Scene.EnterLogin()
        end
    end)

    -- 6. Reset state
    pcall(function()
        if LoginData then
            LoginData.InGame = false
            LoginData.roleId = 0
            LoginData.accessToken = ""
            LoginData.sign = ""
            LoginData.equipmentList = nil
            LoginData.roleList = {}
        end
    end)
    SaveOutput()
end
_G.ForceLogoutToLogin = ForceLogoutToLogin

-- =========================================================================
-- 6. LỌC ĐỒ & THU HỒI / TÁCH TRANG BỊ
-- =========================================================================
local function IsGoodItem(item, subType, excDesList)
    local activeCfg = GetActiveConfig()
    if not activeCfg.keepGoodLines then return false end

    local sInfo = item.serverInfo or item.serverData or {}
    local specialEffectIds = item.specialEffectIds or sInfo.specialEffectIds or item.specials or sInfo.specials
    if specialEffectIds then
        local hasSpecial = false
        pcall(function()
            if type(specialEffectIds) == "table" then
                hasSpecial = (_G.next(specialEffectIds) ~= nil)
            elseif type(specialEffectIds) == "userdata" then
                local count = specialEffectIds.Count or specialEffectIds.Length
                if count and count > 0 then hasSpecial = true end
            end
        end)
        if hasSpecial then return true end
    end

    if not excDesList or #excDesList == 0 then return false end

    if subType == 113 or subType == 114 or subType == 115 or subType == 116 or subType == 117 then
        for _, des in ipairs(excDesList) do
            if string.find(des, "MP tối đa") or string.find(des, "Vàng") or string.find(des, "vàng") then
                return false
            end
        end
        return true
    end

    if subType == 101 or subType == 106 or subType == 108 or subType == 109 or subType == 124 or subType == 181 then
        for _, des in ipairs(excDesList) do
            if string.find(des, "diệt quái") or string.find(des, "HP tăng") or string.find(des, "MP tăng") then
                return false
            end
        end
        return true
    end

    if subType == 36 or subType == 35 or subType == 38 then
        local hasGood = false
        for _, des in ipairs(excDesList) do
            local isCap = string.find(des, "cấp/20") or string.find(des, "cấp")
            local isGoodLine = (string.find(des, "Công Tốc") or string.find(des, "Tấn công")) and not isCap
            if isGoodLine then hasGood = true else return false end
        end
        return hasGood
    end

    if subType == 34 or subType == 37 then
        local hasGood = false
        for _, des in ipairs(excDesList) do
            if string.find(des, "Phòng Ngự") or string.find(des, "Phản DMG") or string.find(des, "Phản") then
                hasGood = true
            else
                return false
            end
        end
        return hasGood
    end

    if subType == 18 or subType == 19 then
        for _, des in ipairs(excDesList) do
            local isValid = false
            if string.find(des, "Công Tốc +2", 1, true) then isValid = true
            elseif string.find(des, "Tỷ lệ Đòn Trác Việt +3.0%", 1, true) then isValid = true
            elseif string.find(des, "Tấn công +cấp/20.0", 1, true) then isValid = true
            elseif string.find(des, "Tấn công +1.0%", 1, true) then isValid = true
            end
            if not isValid then return false end
        end
        return true
    end

    if subType == 26 then
        for _, des in ipairs(excDesList) do
            local isValid = false
            if string.find(des, "Sát thương giảm +2.0%", 1, true) then isValid = true
            elseif string.find(des, "Phản DMG +4.0%", 1, true) then isValid = true
            elseif string.find(des, "Tỉ lệ Phòng Ngự thành công +5.0%", 1, true) then isValid = true
            elseif string.find(des, "HP tối đa +3.0%", 1, true) then isValid = true
            end
            if not isValid then return false end
        end
        return true
    end

    return false
end

-- =========================================================================
-- [MOD FEATURE]: QUY TẮC LỌC TRANG BỊ THU HỒI CHUẨN CLIENT - MỞ RƯƠNG VÀNG & TÚI ĐỒ
-- Mô tả:
--        1. ƯU TIÊN SỐ 1: Trang bị KHÁC HỆ PHÁI (Cross-Career - ví dụ DW nhặt đồ Cung Thủ, Chiến Binh):
--           Xác định 100% là RÁC -> THU HỒI NGAY LẬP TỨC (Bỏ qua giữ dòng Trác Việt vì không bao giờ mặc được).
--        2. CHỈ thu hồi Quần áo (subType 13..17) và Vũ khí / Vũ khí phụ (subType 1..12, 23..25, 56, 57, 81).
--        3. Đồ cũ có Cường hóa thấp (intensify <= 6) không tăng lực chiến (CanUpFight = false) -> Cho phép thu hồi.
--           Chỉ bảo vệ đồ có intensify >= 7 hoặc đồ đang mặc trên người.
--        4. TUYỆT ĐỐI KHÔNG thu hồi Cánh, Nhẫn, Dây chuyền, Ngọc, Sách kỹ năng, Bình máu/mana, Rương, Vé.
-- =========================================================================
local function IsRecyclableEquipment(item)
    if not item or not item.id then return false end
    local tblItem = item.tblItem or (item.data and item.data.tblItem)
    if not tblItem then return false end
    
    local itemId = item.itemId or tblItem.id or (item.data and item.data.itemId) or 0
    local itemType = tblItem.type or 0
    local subType = tblItem.subType or 0
    local itemName = tostring(tblItem.name or item.name or "")

    -- 1. Bỏ qua trang bị đang mặc trên người
    if item.bagGridIndex and item.bagGridIndex >= 100 then return false end
    if item.isEquiped and type(item.isEquiped) == "function" and item:isEquiped() then return false end

    -- 2. Phải là Trang bị (type == 2 hoặc có cấu hình trong cfg_Item_equip)
    local isEquipType = (itemType == 2) or (item.tblEquip ~= nil)
    if not isEquipType and _G.ClientTable and _G.ClientTable.cfg_Item_equipManager and itemId > 0 then
        local eq = _G.ClientTable.cfg_Item_equipManager:TryGetValue(itemId)
        if eq then isEquipType = true end
    end
    if not isEquipType then return false end

    -- 3. Phân loại theo chuẩn subtype client:
    --    - Quần áo / Giáp trụ: 13 (Mũ), 14 (Áo), 15 (Quần), 16 (Găng), 17 (Giày)
    --    - Vũ khí & Vũ khí phụ: 1..12, 23 (Túi tên), 24 (Bao tên cung), 25 (Bao tên nỏ), 56 (Sách phép), 57, 81
    local isArmor = (subType >= 13 and subType <= 17)
    local isWeapon = ((subType >= 1 and subType <= 12) or (subType >= 23 and subType <= 25) or subType == 56 or subType == 57 or subType == 81)
    
    -- CHỈ thu hồi Quần áo & Vũ khí, TUYỆT ĐỐI không động vào các loại khác
    if not (isArmor or isWeapon) then return false end

    -- 4. Phải có giá bán thu hồi
    if string.isNullOrEmpty(tblItem.sell) then return false end

    -- 5. Bỏ qua nếu là Cánh, Nhẫn, Dây chuyền, Bông tai hoặc vật phẩm đặc biệt
    if subType == 18 or subType == 19 or subType == 20 or subType == 21 or subType == 22 or subType == 26 then return false end
    if string.find(itemName, "Cánh") or string.find(itemName, "Nhẫn") or string.find(itemName, "Chuyền") then return false end

    -- 6. [MOD FEATURE]: KIỂM TRA HỆ PHÁI (CROSS-CAREER ITEM)
    -- Nếu trang bị thuộc hệ phái khác (ví dụ DW nhặt Cung, Nỏ, Kiếm hệ khác): 100% RÁC -> THU HỒI NGAY
    local pMe = _G.RoleManager and _G.RoleManager.me
    local myCareer = (pMe and pMe.career) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.career) or 0
    local isOtherCareer = false

    if tblItem.career and tblItem.career ~= "0" and tblItem.career ~= "" then
        local matchCareer = false
        if _G.RoleEquipUtility and _G.RoleEquipUtility.CheckCareerEquip and itemId > 0 then
            pcall(function() matchCareer = _G.RoleEquipUtility.CheckCareerEquip(itemId, myCareer) end)
        end
        if not matchCareer and _G.RoleUtility and _G.RoleUtility.CareerJudge and myCareer > 0 then
            pcall(function()
                local cList = string.split(tostring(tblItem.career), "#")
                for _, cIdStr in ipairs(cList) do
                    local cId = tonumber(cIdStr)
                    if cId and _G.RoleUtility.CareerJudge(myCareer, cId) then
                        matchCareer = true
                        break
                    end
                end
            end)
        end
        if not matchCareer then
            isOtherCareer = true
        end
    end

    if isOtherCareer then
        -- Khác hệ phái: DW vĩnh viễn không thể mặc -> Thu hồi ngay lập tức (nhưng vẫn bảo vệ nếu đang có cường hóa/bồi dưỡng)
        if (item.intensify and item.intensify > 0) or (item.additional and item.additional > 0) then return false end
        return true
    end

    -- 7. ĐỐI VỚI ĐỒ CÙNG HỆ PHÁI:
    -- 7.1. TUYỆT ĐỐI KHÔNG THU HỒI TRANG BỊ CÓ THỂ MẶC TĂNG LỰC CHIẾN (CAN WEAR UP FIGHT / CANT WEAR UP FIGHT)
    if _G.RoleEquipUtility and _G.RoleEquipUtility.CanUpFight then
        local upState = _G.RoleEquipUtility.CanUpFight(item)
        if upState == (_G.EquipUpState and _G.EquipUpState.CanWearUpFight or 1)
            or upState == (_G.EquipUpState and _G.EquipUpState.CantWearUpFight or 2) then
            return false
        end
    end

    -- 7.2. Bỏ qua trang bị có cấp cường hóa cao (>= +7) hoặc tiến cấp cao (>= 7)
    -- Các đồ cũ +1..+6 sẽ được hàm bọc _G.IsRecyclableEquipment ở Main.lua kiểm tra đối chiếu với đồ đang mặc trước khi thu hồi
    if item.intensify and item.intensify >= 7 then return false end
    if item.additional and item.additional >= 7 then return false end

    -- 7.3. Kiểm tra dòng Trác Việt ngon (nếu bật cấu hình giữ dòng)
    local activeCfg = GetActiveConfig()
    if activeCfg and activeCfg.keepGoodLines then
        local excDesList = {}
        local sInfo = item.serverInfo or item.serverData or {}
        local rawExc = item.excellence or sInfo.excellentList or sInfo.excellentInfo or sInfo.excellentAttrs
        local tblEquip = item.tblEquip or {}
        if (not tblEquip.id) and _G.ClientTable and _G.ClientTable.cfg_Item_equipManager and itemId > 0 then
            local eq = _G.ClientTable.cfg_Item_equipManager:TryGetValue(itemId)
            if eq then tblEquip = eq end
        end

        if _G.RoleEquipUtility then
            if rawExc and _G.RoleEquipUtility.GetEquipExcellence then
                pcall(function() excDesList = _G.RoleEquipUtility.GetEquipExcellence(rawExc, tblEquip) end)
            end
            if (#excDesList == 0) and _G.RoleEquipUtility.GetEquipExcellenceDesByServerInfo then
                pcall(function() excDesList = _G.RoleEquipUtility.GetEquipExcellenceDesByServerInfo(sInfo) end)
            end
        end
        if (#excDesList == 0) and item.GetEquipExcellenceDesList then
            pcall(function() excDesList = item:GetEquipExcellenceDesList() end)
        end

        if IsGoodItem and IsGoodItem(item, subType, excDesList) then
            return false
        end
    end

    return true
end
_G.IsRecyclableEquipment = IsRecyclableEquipment

-- 1. Thu hồi đồ Trác Việt thường
local function PerformRecycleExcellence()
    local activeCfg = GetActiveConfig()
    if not activeCfg.autoRecycleExcellence then return end
    pcall(function()
        local items = _G.BagInfoData and _G.BagInfoData.TotalItems
        if not items and _G.BagInfoData and _G.BagInfoData.GetTotalItems then
            pcall(function() items = _G.BagInfoData:GetTotalItems() end)
        end
        if not items then return end

        local recycleMap = {}
        local recycleCount = 0

        for k, item in pairs(items) do
            if item then
                local tblItem = item.tblItem or (item.data and item.data.tblItem) or {}
                local tblEquip = item.tblEquip or (item.data and item.data.tblEquip) or {}
                local itemType = tblItem.type or 0
                local itemId = tblItem.id or item.itemId or (item.data and item.data.itemId) or 0
                local subType = tblItem.subType or 0
                local itemCount = item.count or (item.data and item.data.count) or 1

                if itemType == 2 or (tblEquip and tblEquip.id) then
                    if (not tblEquip or not tblEquip.id) and itemId > 0 and _G.ClientTable and _G.ClientTable.cfg_Item_equipManager then
                        pcall(function()
                            local eq = _G.ClientTable.cfg_Item_equipManager:TryGetValue(itemId)
                            if eq then tblEquip = eq end
                        end)
                    end
                    tblEquip = tblEquip or {}

                    local excDesList = {}
                    local sInfo = item.serverInfo or item.serverData or {}
                    local rawExc = item.excellence or sInfo.excellentList or sInfo.excellentInfo or sInfo.excellentAttrs

                    if _G.RoleEquipUtility then
                        if rawExc and _G.RoleEquipUtility.GetEquipExcellence then
                            pcall(function() excDesList = _G.RoleEquipUtility.GetEquipExcellence(rawExc, tblEquip) end)
                        end
                        if (#excDesList == 0) and _G.RoleEquipUtility.GetEquipExcellenceDesByServerInfo then
                            pcall(function() excDesList = _G.RoleEquipUtility.GetEquipExcellenceDesByServerInfo(sInfo) end)
                        end
                    end
                    if (#excDesList == 0) and item.GetEquipExcellenceDesList then
                        pcall(function() excDesList = item:GetEquipExcellenceDesList() end)
                    end

                    local name = tblItem.name or item.name or ""
                    local isExcellenceItem = (string.find(name, "Trác Việt") ~= nil) or (#excDesList > 0)

                    local isArmor = (subType >= 13 and subType <= 17)
                    local isWeapon = ((subType >= 1 and subType <= 12) or subType == 24 or subType == 25 or subType == 56 or subType == 57 or subType == 81)

                    if isExcellenceItem and (isArmor or isWeapon) then
                        local isGood = false
                        if activeCfg.keepGoodLines then
                            if isArmor then
                                local hasHP, hasReflect = false, false
                                for _, str in ipairs(excDesList) do
                                    if str then
                                        if string.find(str, "HP tối đa +4.0%", 1, true) then hasHP = true end
                                        if string.find(str, "Phản DMG +5.0%", 1, true) then hasReflect = true end
                                    end
                                end
                                if hasHP and hasReflect then isGood = true end
                            elseif isWeapon then
                                local hasSpeed, hasAtk = false, false
                                for _, str in ipairs(excDesList) do
                                    if str then
                                        if string.find(str, "Công Tốc +7", 1, true) then hasSpeed = true end
                                        if string.find(str, "Tấn công +2.0%", 1, true) then hasAtk = true end
                                    end
                                end
                                if hasSpeed and hasAtk then isGood = true end
                            end
                        end

                        local GUID = item.id or (item.data and item.data.id)
                        local hasHighEnhance = ((tonumber(item.intensify or 0) or 0) >= 7) or ((tonumber(item.additional or 0) or 0) >= 7)
                        local upSt = (_G.RoleEquipUtility and _G.RoleEquipUtility.CanUpFight and _G.RoleEquipUtility.CanUpFight(item)) or 0
                        local isUpFight = (upSt == 1 or upSt == 2)
                        if not isGood and not hasHighEnhance and not isUpFight and GUID and (not _G.IsRecyclableEquipment or _G.IsRecyclableEquipment(item)) then
                            recycleMap[GUID] = itemCount
                            recycleCount = recycleCount + 1
                        end
                    end
                end
            end
        end

        if recycleCount > 0 then
            local wayType = (_G.RecycleWayType and _G.RecycleWayType.BlackSmith) or 2
            pcall(function()
                if _G.networkRequest and _G.networkRequest.ReqItemRecycle then
                    _G.networkRequest.ReqItemRecycle(recycleMap, wayType)
                elseif _G.NetManager and _G.ItemRecycleMessage and _G.ItemRecycleMessage.ReqItemRecycle then
                    _G.NetManager.Send(_G.ItemRecycleMessage.ReqItemRecycle, { recycleItems = recycleMap, recycleType = wayType })
                end
            end)
            Log("-> Đã gửi lệnh THU HỒI " .. tostring(recycleCount) .. " món đồ Trác Việt rác!")
            SaveOutput()
        end
    end)
end

-- 2. Tách Trang sức Trác Việt & Tách Đồ Bộ
local function PerformSmeltEquipments()
    local activeCfg = GetActiveConfig()
    pcall(function()
        local items = _G.BagInfoData and _G.BagInfoData.TotalItems
        if not items and _G.BagInfoData and _G.BagInfoData.GetTotalItems then
            pcall(function() items = _G.BagInfoData:GetTotalItems() end)
        end
        if not items then return end

        local smeltItems = {}

        for k, item in pairs(items) do
            if item then
                local tblItem = item.tblItem or (item.data and item.data.tblItem) or {}
                local tblEquip = item.tblEquip or (item.data and item.data.tblEquip) or {}
                local itemType = tblItem.type or 0
                local itemId = tblItem.id or item.itemId or (item.data and item.data.itemId) or 0
                local subType = tblItem.subType or 0

                if itemType == 2 or (tblEquip and tblEquip.id) then
                    if (not tblEquip or not tblEquip.id) and itemId > 0 and _G.ClientTable and _G.ClientTable.cfg_Item_equipManager then
                        pcall(function()
                            local eq = _G.ClientTable.cfg_Item_equipManager:TryGetValue(itemId)
                            if eq then tblEquip = eq end
                        end)
                    end
                    tblEquip = tblEquip or {}

                    local shouldSmelt = false

                    if activeCfg.autoSmeltExcellenceAccessory and (subType == 18 or subType == 19 or subType == 26) then
                        shouldSmelt = true
                    end

                    if activeCfg.autoSmeltSuit then
                        local isSuit = (tblEquip.suitId and tblEquip.suitId > 0) or 
                                       (subType == 35 or subType == 38 or subType == 36 or subType == 34 or subType == 37) or
                                       (subType >= 113 and subType <= 117) or
                                       (subType == 101 or subType == 106 or subType == 108 or subType == 109 or subType == 124 or subType == 181)
                        if isSuit then
                            shouldSmelt = true
                        end
                    end

                    if shouldSmelt and activeCfg.keepGoodLines then
                        local excDesList = {}
                        local sInfo = item.serverInfo or item.serverData or {}
                        local rawExc = item.excellence or sInfo.excellentList or sInfo.excellentInfo or sInfo.excellentAttrs

                        if _G.RoleEquipUtility then
                            if rawExc and _G.RoleEquipUtility.GetEquipExcellence then
                                pcall(function() excDesList = _G.RoleEquipUtility.GetEquipExcellence(rawExc, tblEquip) end)
                            end
                            if (#excDesList == 0) and _G.RoleEquipUtility.GetEquipExcellenceDesByServerInfo then
                                pcall(function() excDesList = _G.RoleEquipUtility.GetEquipExcellenceDesByServerInfo(sInfo) end)
                            end
                        end
                        if (#excDesList == 0) and item.GetEquipExcellenceDesList then
                            pcall(function() excDesList = item:GetEquipExcellenceDesList() end)
                        end

                        if IsGoodItem(item, subType, excDesList) then
                            shouldSmelt = false
                        end
                    end

                    local hasHighEnhance = ((tonumber(item.intensify or 0) or 0) >= 7) or ((tonumber(item.additional or 0) or 0) >= 7)
                    local upSt = (_G.RoleEquipUtility and _G.RoleEquipUtility.CanUpFight and _G.RoleEquipUtility.CanUpFight(item)) or 0
                    local isUpFight = (upSt == 1 or upSt == 2)
                    if shouldSmelt and not hasHighEnhance and not isUpFight and item.id and (not _G.IsRecyclableEquipment or _G.IsRecyclableEquipment(item)) then
                        table.insert(smeltItems, item.id)
                    end
                end
            end
        end

        if #smeltItems > 0 then
            local batch = {}
            local batchCount = 0
            for i, id in ipairs(smeltItems) do
                table.insert(batch, id)
                if #batch >= 4 or i == #smeltItems then
                    if _G.networkRequest and _G.networkRequest.ReqEquipDecompose then
                        _G.networkRequest.ReqEquipDecompose(batch)
                        batchCount = batchCount + #batch
                    end
                    batch = {}
                end
            end
            Log("-> Đã gửi lệnh TÁCH " .. tostring(batchCount) .. " món Đồ Bộ & Trang Sức Trác Việt!")
            SaveOutput()
        end
    end)
end

-- =========================================================================
-- 7. MỞ RƯƠNG VÀNG THEO ĐỢT (MỞ 20 -> HÚT ĐỒ -> THU HỒI/TÁCH 20 ĐỒ -> MỞ TIẾP)
-- =========================================================================
StartGoldenChestProcess = function(onFinished)
    Log("--- [BƯỚC 5] BẮT ĐẦU MỞ RƯƠNG VÀNG (BATCH 20/20 LOOT & SMELT) ---")
    ApplyFovAndSpeed()

    _G.Mod_AutoOpenGoldenChest_Enabled = true
    _G.Mod_GoldenChestState = "INIT_CLEAN"
    _G.Mod_GoldenChestWaitTime = 0
    _G.Mod_GoldenChestBatchIds = {}
    local openedBatchCount = 0

    local chestTimer = nil
    chestTimer = Timer.StartLoopForever(0.1, function()
        if not _G.Mod_AutoOpenGoldenChest_Enabled then
            if chestTimer then Timer.Stop(chestTimer) end
            return
        end

        pcall(function()
            local nowTime = (CS.UnityEngine.Time and CS.UnityEngine.Time.realtimeSinceStartup) or os.clock()

            -- 1. Dọn dẹp túi ban đầu trước khi mở đợt đầu tiên
            if _G.Mod_GoldenChestState == "INIT_CLEAN" then
                Log("-> [PRE-CLEAN] Dọn sạch túi đồ rác trước khi mở rương...")
                PerformRecycleExcellence()
                PerformSmeltEquipments()
                VacuumAllMapDropItems()
                _G.Mod_GoldenChestWaitTime = nowTime + DELAY
                _G.Mod_GoldenChestState = "WAIT_INIT"

            elseif _G.Mod_GoldenChestState == "WAIT_INIT" then
                VacuumAllMapDropItems()
                if nowTime >= (_G.Mod_GoldenChestWaitTime or 0) then
                    _G.Mod_GoldenChestState = "OPEN"
                end

            -- 2. Tìm rương vàng trong túi và mở tối đa 20 cái
            elseif _G.Mod_GoldenChestState == "OPEN" then
                local activeCfg = GetActiveConfig()
                local maxBatches = activeCfg.maxChestBatches or 3
                if openedBatchCount >= maxBatches then
                    _G.Mod_AutoOpenGoldenChest_Enabled = false
                    if chestTimer then Timer.Stop(chestTimer) end

                    Log(string.format("-> [TEST LIMIT] ĐÃ HOÀN THÀNH %d ĐỢT MỞ RƯƠNG VÀNG! Dừng mở để giữ rương test tiếp...", openedBatchCount))
                    VacuumAllMapDropItems()
                    PerformRecycleExcellence()
                    PerformSmeltEquipments()
                    SaveOutput()

                    if onFinished then
                        Timer.Start(DELAY, function() onFinished() end)
                    end
                    return
                end

                local items = _G.BagInfoData and _G.BagInfoData.TotalItems
                if not items and _G.BagInfoData and _G.BagInfoData.GetTotalItems then
                    pcall(function() items = _G.BagInfoData:GetTotalItems() end)
                end

                local targetChestId = nil
                local targetChestCount = 0

                if items then
                    for k, item in pairs(items) do
                        if item then
                            local tblItem = item.tblItem or (item.data and item.data.tblItem) or {}
                            local name = tblItem.name or item.name or ""
                            local itemCount = item.count or (item.data and item.data.count) or 1
                            local itemType = tblItem.type or 0

                            if itemType == 5 and string.find(name, "Rương Vàng") then
                                targetChestId = item.id or (item.data and item.data.id)
                                targetChestCount = itemCount
                                break
                            end
                        end
                    end
                end

                -- Nếu không còn Rương Vàng nào nữa -> Kết thúc!
                if not targetChestId or targetChestCount == 0 then
                    _G.Mod_AutoOpenGoldenChest_Enabled = false
                    if chestTimer then Timer.Stop(chestTimer) end

                    Log("-> ĐÃ MỞ HẾT SẠCH TOÀN BỘ RƯƠNG VÀNG!")
                    VacuumAllMapDropItems()
                    PerformRecycleExcellence()
                    PerformSmeltEquipments()
                    SaveOutput()

                    if onFinished then
                        Timer.Start(DELAY, function() onFinished() end)
                    end
                    return
                end

                -- Mở tối đa 20 rương cho đợt này
                local openBatch = math.min(20, targetChestCount)
                openedBatchCount = openedBatchCount + 1
                Log(string.format("-> [ĐỢT %d/%d] Mở %d Rương Vàng (Còn lại trong stack: %d)...", openedBatchCount, maxBatches, openBatch, targetChestCount - openBatch))
                
                _G.Mod_GoldenChestBatchIds = {}
                if _G.networkRequest and _G.networkRequest.ReqUseItem then
                    _G.networkRequest.ReqUseItem(openBatch, targetChestId)
                end

                _G.Mod_GoldenChestWaitTime = nowTime + math.max(1.0, DELAY)
                _G.Mod_GoldenChestState = "WAIT_DROP"

            -- 3. Chờ cho 20 món đồ rớt ra và liên tục hút sạch vào túi
            elseif _G.Mod_GoldenChestState == "WAIT_DROP" then
                VacuumAllMapDropItems()
                if nowTime >= (_G.Mod_GoldenChestWaitTime or 0) then
                    _G.Mod_GoldenChestState = "RECYCLE"
                end

            -- 4. Xử lý thu hồi / tách sạch sẽ 20 món đồ vừa nhặt vào túi
            elseif _G.Mod_GoldenChestState == "RECYCLE" then
                VacuumAllMapDropItems()
                PerformRecycleExcellence()
                PerformSmeltEquipments()
                _G.Mod_GoldenChestWaitTime = nowTime + DELAY
                _G.Mod_GoldenChestState = "WAIT_SYNC"

            -- 5. Chờ DELAY cho túi đồ đồng bộ dọn chỗ trống rồi mới mở tiếp 20 rương đợt sau
            elseif _G.Mod_GoldenChestState == "WAIT_SYNC" then
                VacuumAllMapDropItems()
                if nowTime >= (_G.Mod_GoldenChestWaitTime or 0) then
                    _G.Mod_GoldenChestState = "OPEN"
                end
            end
        end)
    end)
end

-- =========================================================================
-- =========================================================================
-- KHAI BÁO FORWARD FUNCTIONS ĐỂ CÁC BƯỚC GỌI NHAU TỰ ĐỘNG
-- =========================================================================
local GenerateUniqueRoleName
local CreateRoleAndEnterGame

local NamePrefixes = {
    "Rex", "Leo", "Kai", "Ken", "Zin", "Max", "Vut", "Roy", "Ben", "Sam", "Tom", "Zen", "Lux", "Fox", "Dan", "Jin",
    "Ken", "Jay", "Ron", "Ace", "Neo", "Sky", "Ray", "Taj", "Kev", "Ian", "Eli", "Guy", "Lee", "Ted", "Val", "Zak"
}

GenerateUniqueRoleName = function()
    local realTime = 0
    pcall(function() realTime = CS.UnityEngine.Time.realtimeSinceStartup end)
    local seed = os.time() + math.floor(realTime * 1000)
    math.randomseed(seed)
    local p = NamePrefixes[math.random(1, #NamePrefixes)]
    local t = (os.time() + math.random(1, 999)) % 46656 -- 36^3 = 46656 (3 ký tự)
    local b36 = "0123456789abcdefghijklmnopqrstuvwxyz"
    local s = ""
    for i = 1, 3 do
        local rem = t % 36
        s = string.sub(b36, rem + 1, rem + 1) .. s
        t = math.floor(t / 36)
    end
    return p .. s -- Tổng đúng 6 ký tự (ví dụ: Rex8k2, Leo9m1)
end

CreateRoleAndEnterGame = function(targetIdx)
    if _G.IsRoleCreating or _G.HasCreatedRoleForTarget then
        Log(string.format("-> [BỎ QUA] Đang hoặc đã hoàn thành tạo nhân vật cho slot [%d]...", targetIdx))
        return
    end
    _G.IsRoleCreating = true
    _G.HasCreatedRoleForTarget = true

    local newName = GenerateUniqueRoleName()
    local targetCareer = 12 -- Pháp Sư (Dark Wizard - DW)
    local careerName = "Pháp Sư (Dark Wizard - DW)"
    local targetSex = 1 -- BẮT BUỘC 1 TRÊN TẤT CẢ CÁC HỆ (KHÔNG PHẢI 2)!

    Log("=========================================================================")
    Log(string.format(">>> [TẠO NHÂN VẬT] PHÁT HIỆN SLOT [%d/4] CHƯA CÓ NHÂN VẬT! <<<", targetIdx))
    Log(string.format(">>> ĐANG TẠO MỚI NHÂN VẬT: Tên = %s | Hệ = %s <<<", newName, careerName))
    Log("=========================================================================")
    SaveOutput()

    -- 1. Lắng nghe event tạo nhân vật thành công từ Server
    if _G.TestEventContainer then
        _G.TestEventContainer:Regist(Event.Login_CreateRole, function()
            Log("[EVENT] Login_CreateRole -> TẠO NHÂN VẬT THÀNH CÔNG!")
            SaveOutput()

            pcall(function()
                if RoleDeclareManager and RoleDeclareManager.GetRoleInformation then
                    RoleDeclareManager.GetRoleInformation()
                end
                if NetManager and NetManager.Send and UserMessage and UserMessage.ReqGetRoleList then
                    NetManager.Send(UserMessage.ReqGetRoleList, {})
                end
            end)

            -- Chờ server cập nhật LoginData.roleList đầy đủ
            Timer.Start(DELAY * 2, function()
                if _G.LoginData and _G.LoginData.InGame then
                    return
                end
                local roles = LoginData.roleList or {}
                Log(string.format("-> Danh sách nhân vật sau khi tạo: %d nhân vật. Tiến hành chọn nhân vật %d...", #roles, targetIdx))
                SelectRoleByIndex(targetIdx)
            end)
        end)
    end

    -- 2. Thiết lập playerCreateName trong LoginData để UI bắt đúng
    if _G.LoginData then
        _G.LoginData.playerCreateName = newName
    end

    -- 3. Tương tác trực tiếp nếu giao diện Login_LoginCreateRoleUI đang mở
    local createUI = nil
    pcall(function()
        if _G.UIManager and _G.UIManager.GetUiByName then
            createUI = _G.UIManager.GetUiByName("Login_LoginCreateRoleUI")
        end
    end)

    if createUI and not IsNil(createUI) then
        pcall(function()
            if createUI.SelectCareer then
                createUI:SelectCareer(targetCareer)
            end
            if createUI.tog_magic and createUI.tog_magic.SetIsOn then
                createUI.tog_magic:SetIsOn(true)
            end
            if createUI.InputField_Name and createUI.InputField_Name.SetInputText then
                createUI.InputField_Name:SetInputText(newName)
            end
            if createUI.Button_OkOnClick then
                Log("-> Kích hoạt Button_OkOnClick trên giao diện LoginCreateRoleUI...", true)
                createUI:Button_OkOnClick()
            end
        end)
    else
        -- Gửi trực tiếp gói tin tạo nhân vật tới server
        Log("-> Gửi gói tin ReqCreateRole trực tiếp tới server...", true)
        if _G.networkRequest and _G.networkRequest.ReqCreateRole then
            _G.networkRequest.ReqCreateRole(newName, targetSex, targetCareer)
        elseif NetManager and NetManager.Send and UserMessage and UserMessage.ReqCreateRole then
            NetManager.Send(UserMessage.ReqCreateRole, { roleName = newName, sex = targetSex, career = targetCareer })
        end
    end

    -- 4. Bộ đệm an toàn tự động thử lại sau 6 giây nếu chưa có phản hồi
    Timer.Start(6.0, function()
        if _G.LoginData and _G.LoginData.InGame then return end
        local pMe = _G.RoleManager and _G.RoleManager.me
        if pMe and (pMe.level or (pMe.data and pMe.data.level)) then return end
        local roles = (LoginData and LoginData.roleList) or {}
        if #roles == 0 then
            _G.IsRoleCreating = false
            _G.HasCreatedRoleForTarget = false
            Log("-> [RETRY]: Sau 6s chưa thấy phản hồi tạo nhân vật, tự động thử lại...", true)
            CreateRoleAndEnterGame(targetIdx)
        end
    end)
end

-- =========================================================================
-- 8. TỰ ĐỘNG CHỌN NHÂN VẬT (SELECT ROLE BY INDEX 1..4) & ĐỔI TÀI KHOẢN
-- =========================================================================
SelectRoleByIndex = function(targetIdx)
    local pMe = _G.RoleManager and _G.RoleManager.me
    if (_G.LoginData and _G.LoginData.InGame) or (pMe and (pMe.level or (pMe.data and pMe.data.level))) then
        return
    end

    local roles = LoginData.roleList or {}
    if targetIdx < 1 then targetIdx = 1 end

    -- BẢO VỆ & XỬ LÝ TÀI KHOẢN MỚI: Nếu danh sách nhân vật chưa có bất kỳ ai (#roles == 0)
    -- Đây là tài khoản mới tinh chưa tạo nhân vật -> Tự động tạo mới nhân vật ở Slot 1!
    if not roles or #roles == 0 then
        Log("-> [TÀI KHOẢN MỚI]: Chưa có nhân vật nào trên máy chủ này (#roles == 0) -> Tự động tạo mới nhân vật ở Slot 1!", true)
        CreateRoleAndEnterGame(1)
        return
    end

    -- Nếu slot nhân vật này chưa có (nhưng #roles > 0, ví dụ có 2 nhân vật mà cần chọn slot 3)
    if targetIdx > #roles then
        if not _G.HasCreatedRoleForTarget then
            Log(string.format("Tài khoản hiện có %d nhân vật. Slot [%d] chưa có -> Bắt đầu tạo mới nhân vật!", #roles, targetIdx))
            CreateRoleAndEnterGame(targetIdx)
        else
            Log(string.format("-> [ĐANG ĐỒNG BỘ] Đang chờ server nạp slot [%d] (Hiện có: %d)...", targetIdx, #roles))
            Timer.Start(1.0, function()
                SelectRoleByIndex(targetIdx)
            end)
        end
        return
    end

    _G.IsRoleCreating = false
    local targetRole = roles[targetIdx]
    local info = targetRole.info or targetRole.data or targetRole
    local roleId = tonumber(info.roleId or info.id or targetRole.roleId or targetRole.id)
    local roleName = tostring(info.name or info.roleName or targetRole.name or ("Role_" .. targetIdx))
    local roleLevel = tonumber(info.level or info.roleLevel or targetRole.level or 1)
    local createTime = tonumber(info.createTime or targetRole.createTime or 1)

    _G.ActiveRoleIndex = targetIdx
    _G.ActiveRoleConfig = GetCurrentRoleConfig(targetIdx, roleName)

    Log("=========================================================================")
    Log(string.format(">>> ĐANG CHỌN NHÂN VẬT [%d/%d] TRÊN PEDESTAL: %s (ID: %s | Level: %s) <<<", 
        targetIdx, #roles, tostring(roleName), tostring(roleId), tostring(roleLevel)))
    Log(string.format("   Cấu hình áp dụng: Tự động Match Bãi Train theo Phòng Thủ | Rương: %s đợt | Giữ dòng ngon: %s",
        tostring(_G.ActiveRoleConfig.maxChestBatches), tostring(_G.ActiveRoleConfig.keepGoodLines)))
    Log("=========================================================================")
    SaveOutput()

    -- 1. Thiết lập LoginData
    LoginData.roleId = roleId
    LoginData.roleName = roleName
    LoginData.roleLevel = roleLevel
    LoginData.createTime = createTime
    LoginData.InGame = false

    -- 2. Di chuyển hiệu ứng vòng tròn chọn (Select Effect) sang nhân vật targetIdx trong UI
    pcall(function()
        local curRoleUI = UIManager.GetUiByName("Login_LoginRoleUI")
        if curRoleUI then
            curRoleUI.loadingPanelIsLoaded = true
            if curRoleUI.RoleModelInfoTbl and curRoleUI.RoleModelInfoTbl[targetIdx] then
                curRoleUI.curRole = curRoleUI.RoleModelInfoTbl[targetIdx]
                if curRoleUI.ShowSelectEffect then curRoleUI:ShowSelectEffect() end
                if curRoleUI.ShowDeleteBtn then curRoleUI:ShowDeleteBtn() end
                if curRoleUI.ShowRoleState then curRoleUI:ShowRoleState() end
            end
        end
    end)

    -- 3. Chờ đúng DELAY (1.0s) rồi mới gửi gói tin ReqChooseRole với roleId chuẩn xác
    Timer.Start(DELAY, function()
        Log(string.format("-> GỬI LỆNH ReqChooseRole: roleId = %s (Tên: %s)...", tostring(roleId), tostring(roleName)))
        SaveOutput()
        
        if _G.networkRequest and _G.networkRequest.ReqChooseRole then
            _G.networkRequest.ReqChooseRole(roleId)
        elseif NetManager and NetManager.Send and UserMessage and UserMessage.ReqChooseRole then
            NetManager.Send(UserMessage.ReqChooseRole, { roleId = roleId })
        end
    end)
end
_G.SelectRoleByIndex = SelectRoleByIndex

SwitchToNextRoleOrAccount = function()
    local curRole = _G.CurrentRoleIndex or 1
    local nextRole = curRole + 1
    if nextRole > 4 then
        nextRole = 1
    end

    Log("=========================================================================", true)
    Log(string.format(">>> [HOÀN TẤT SLOT %d]: Đã xong chu trình farm, trang bị, mở rương! <<<", curRole), true)
    Log(string.format(">>> [CHUYỂN SANG SLOT %d/4]: Bắt đầu chu trình Logout sạch sẽ > Login lại từ đầu... <<<", nextRole), true)
    Log("=========================================================================", true)
    SaveOutput()

    if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
        _G.FloatingWordUtility.QuickMsg(string.format("[CHUYỂN SLOT] Xong Slot %d -> Logout & Login vào Slot %d", curRole, nextRole))
    end

    -- Dừng tất cả các timer hiện tại của slot cũ
    pcall(function()
        if _G.Global30sUpgradeTimer then Timer.Stop(_G.Global30sUpgradeTimer); _G.Global30sUpgradeTimer = nil end
        if _G.BotQuestMonitorTimer then Timer.Stop(_G.BotQuestMonitorTimer); _G.BotQuestMonitorTimer = nil end
        if _G.Bot_FarmMonitorTimer then Timer.Stop(_G.Bot_FarmMonitorTimer); _G.Bot_FarmMonitorTimer = nil end
        if _G.Mod_InstanceMonitorTimer then Timer.Stop(_G.Mod_InstanceMonitorTimer); _G.Mod_InstanceMonitorTimer = nil end
    end)

    _G.CurrentRoleIndex = nextRole
    _G.TargetRoleIndex = nextRole
    _G.HasCreatedRoleForTarget = false
    _G.IsRoleCreating = false

    Timer.Start(1.5, function()
        ForceLogoutToLogin()
        Timer.Start(2.5, function()
            StartFullLoginProcess()
        end)
    end)
end
_G.SwitchToNextRoleOrAccount = SwitchToNextRoleOrAccount

-- =========================================================================
-- 9. DỊCH CHUYỂN TỚI MAP TRAIN & BẬT AUTO ĐÁNH QUÁI
-- =========================================================================
local function TriggerAutoFight()
    pcall(function()
        local pMe = _G.RoleManager and _G.RoleManager.me
        if pMe then
            if pMe.StopMove then pMe:StopMove() end
            if pMe.SetAutoFight then
                pMe:SetAutoFight(_G.AutoFightStrKey and _G.AutoFightStrKey.AutoFight or "AutoFight")
            end
            if pMe.meAutoFight and pMe.meAutoFight.SetAutoFightHookStart then
                pMe.meAutoFight:SetAutoFightHookStart(true)
            end
        end
        if _G.AutoTaskManage and _G.AutoTaskManage.SetCurRoleOperate then
            _G.AutoTaskManage.SetCurRoleOperate(_G.AutoTaskOperateType and _G.AutoTaskOperateType.AutoFight or 2)
        end
        if _G.QiJiHelperData and _G.QiJiHelperData.SetAutoFightData then
            _G.QiJiHelperData.SetAutoFightData(true)
        end
        if _G.QiJiHelperData and _G.QiJiHelperData.SetAutoReturnHome then
            _G.QiJiHelperData.SetAutoReturnHome(true)
        end
        if _G.EventManager and _G.EventManager.Dispatch and _G.Event and _G.Event.CloseKillMonsterCard then
            _G.EventManager.Dispatch(_G.Event.CloseKillMonsterCard)
        end
    end)
end

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG THU HỒI TRANG BỊ RÁC TRONG TÚI (QUẦN ÁO, GIÁP, VŨ KHÍ - KHÔNG CẦN VIP)
-- Mô tả: Áp dụng chuẩn quy tắc lọc trang bị như Mở Rương Vàng:
--        - CHỈ thu hồi Quần Áo (subType 13..17: Mũ, Áo, Quần, Găng, Giày) & Vũ khí (subType 1..12, 24, 25, 56, 57, 81).
--        - TUYỆT ĐỐI KHÔNG đụng vào Cánh, Nhẫn, Dây chuyền, Ngọc, Sách kỹ năng, Bình máu/mana, Rương, Vé.
--        - Gửi gói tin ReqItemRecycle qua BlackSmith (Type 2 - không cần VIP).
-- =========================================================================
AutoRecycleBagItems = function()
    local pMe = _G.RoleManager and _G.RoleManager.me
    local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
    -- [QUY TẮC THU HỒI]: Chỉ thực hiện thu hồi định kỳ khi nhân vật đạt Level >= 50
    -- Để bảo toàn toàn bộ trang bị tân thủ (như Khiên DW, Áo, Quần) tránh bị thu hồi sớm
    if curLvl < 50 then return 0 end

    local recycledCount = 0
    pcall(function()
        if not _G.BagInfoData then return end
        local itemsList = _G.BagInfoData.TotalItems
        if not itemsList or table.count(itemsList) == 0 then
            if _G.BagInfoData.GetTotalBag then
                itemsList = _G.BagInfoData.GetTotalBag()
            end
        end
        if not itemsList then return end

        _G.BagInfoData.RecycleItemTbl = _G.BagInfoData.RecycleItemTbl or {}
        local sendItems = {}
        local itemNames = {}

        for _, item in pairs(itemsList) do
            if item and item.id and _G.IsRecyclableEquipment(item) then
                local tblItem = item.tblItem or (item.data and item.data.tblItem) or {}
                local c = item.count or (item.data and item.data.count) or 1
                sendItems[item.id] = c
                _G.BagInfoData.RecycleItemTbl[item.bagGridIndex or 0] = {
                    id = item.id,
                    count = c,
                    sell = tblItem.sell or "1001#100",
                    bind = item.bind or 1,
                    bagIndex = item.bagGridIndex or 0
                }
                local nameStr = tblItem.name or item.name or ("Item_" .. tostring(item.id))
                table.insert(itemNames, tostring(nameStr))
            end
        end

        recycledCount = table.count(sendItems)
        if recycledCount > 0 then
            pcall(function()
                local wayType = (_G.RecycleWayType and _G.RecycleWayType.BlackSmith) or 2
                if _G.networkRequest and _G.networkRequest.ReqItemRecycle then
                    _G.networkRequest.ReqItemRecycle(sendItems, wayType)
                elseif _G.NetManager and _G.ItemRecycleMessage and _G.ItemRecycleMessage.ReqItemRecycle then
                    _G.NetManager.Send(_G.ItemRecycleMessage.ReqItemRecycle, { recycleItems = sendItems, recycleType = wayType })
                end
            end)

            if _G.UIID and _G.UIID.BagSellInfoUI and _G.UIManager and _G.UIManager.IsVisible(_G.UIID.BagSellInfoUI) then
                _G.UIManager.Hide(_G.UIID.BagSellInfoUI)
            end
            if _G.UIID and _G.UIID.PromptTipUI and _G.UIManager and _G.UIManager.IsVisible(_G.UIID.PromptTipUI) then
                _G.UIManager.Hide(_G.UIID.PromptTipUI)
            end

            Log(string.format(">>> [THU HỒI]: Đã thu hồi %d món trang bị rác <<<", recycledCount), true)
            SaveOutput()
        else
            Log(">>> [THU HỒI]: Túi đồ sạch, không có trang bị rác cần thu hồi <<<", false)
        end

        if PerformSmeltEquipments then
            PerformSmeltEquipments()
        end
    end)
    return recycledCount
end
_G.AutoRecycleBagItems = AutoRecycleBagItems

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG CHỌN BÃI FARM PHÙ HỢP VỚI PHÒNG THỦ & DỊCH CHUYỂN TỨC THÌ
-- Mô tả: Dựa vào Map hiện tại và Chỉ số Phòng thủ thực tế của nhân vật:
--        1. Lấy chỉ số Phòng thủ hiện tại (monsterDamageAbsorptionShow).
--        2. Quét danh sách các bãi quái trong map từ ClientTable & Bảng chuẩn game.
--        3. SO SÁNH PHÒNG THỦ:
--           - Chỉ chọn bãi quái có: Thủ nhân vật >= Thủ yêu cầu (defenseBase) để TUYỆT ĐỐI KHÔNG BỊ CHẾT.
--           - Trong số các bãi an toàn, CHỌN BÃI CÓ EXP & CẤP ĐỘ CAO NHẤT để cày cấp tối đa.
--           - Nếu nhân vật chưa đủ thủ cho bất kỳ bãi nào: Chọn bãi nhỏ nhất map để giảm thiểu sát thương.
--        4. Dịch chuyển tức thì đến bãi đã chọn và bật AutoFight cày quái.
-- =========================================================================
-- 9. TỰ ĐỘNG CHỌN BÃI TRAIN THEO PHÒNG THỦ & DỊCH CHUYỂN TỨC THÌ
-- Mô tả: Bỏ hoàn toàn cấu hình cứng MapId và tọa độ xy.
--        Hệ thống tự động:
--        1. Nhận diện Map train phù hợp theo Level của nhân vật (hoặc dùng Map hiện tại nếu đang ở map train).
--        2. Quét toàn bộ các bãi quái trong map.
--        3. Đối chiếu Phòng thủ thực tế của nhân vật: Chọn bãi có EXP cao nhất mà Thủ nhân vật >= Thủ yêu cầu (defenseBase).
--        4. Dịch chuyển tức thì đến bãi quái đã chọn và bật AutoFight.
-- =========================================================================
TeleportToTrainMapAndFarm = function(onFinished)
    ApplyFovAndSpeed()
    local pMe = _G.RoleManager and _G.RoleManager.me
    local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or 1)
    local curMap = (_G.SceneData and _G.SceneData.mapId) or 0
    curMap = tonumber(curMap)
    if curMap <= 0 then curMap = 1003 end

    -- 1. CHỌN MAP LUYỆN CẤP:
    local targetMap = curMap
    if curMap >= 1000000 or curMap <= 0 then
        -- Nếu đang ở trong Phó bản (Map ID >= 1,000,000) hoặc map không hợp lệ:
        if curLvl >= 180 then targetMap = 1009 -- Tarkan
        elseif curLvl >= 130 then targetMap = 1008 -- Atlantis
        elseif curLvl >= 80 then targetMap = 100502 -- Lost Tower 2
        elseif curLvl >= 40 then targetMap = 100201 -- Dungeon 1
        else targetMap = 1003 -- Devias
        end
    elseif curLvl >= 200 then
        -- Cấp >= 200 (Đã hoàn tất mạch nhiệm vụ tân thủ và mở các map cấp cao):
        if curMap < 1005 then
            if curLvl >= 290 then
                targetMap = 1039 -- Di Chỉ Kanturu
            elseif curLvl >= 260 then
                targetMap = 1038 -- Phế Tích Kanturu
            elseif curLvl >= 220 then
                targetMap = 1011 -- Icarus
            elseif curLvl >= 180 then
                targetMap = 1034 -- Aida
            elseif curLvl >= 130 then
                targetMap = 1008 -- Atlantis
            elseif curLvl >= 80 then
                targetMap = 100502 -- Lost Tower 2
            elseif curLvl >= 40 then
                targetMap = 100201 -- Dungeon 1
            else
                targetMap = 1003 -- Devias
            end
        end
    else
        -- Cấp < 200:
        -- Nếu nhân vật đang ở Lost Tower 7 (100507) hoặc map cũ mà đã đạt Lv >= 140:
        -- Hoặc đang ở Tarkan (1009 / 100901): Luôn ưu tiên giữ vững Tarkan!
        if curMap == 1009 or curMap == 100901 or (curLvl >= 140 and (curMap == 100507 or curMap == 1005 or curMap == 1008)) then
            targetMap = 1009
        else
            targetMap = curMap
        end
    end

    Log(string.format("[Luyện Cấp] : Chọn bãi quái tối ưu tại Map %d (Cấp nhân vật: %d)", targetMap, curLvl), true)
    SaveOutput()

    -- 2. Dịch chuyển tới bãi farm tối ưu của map
    TeleportToBestFarmPoint(targetMap)

    -- 3. Bật AutoFight & Chờ 3s vào trạng thái chiến đấu ổn định trước khi đổi acc
    Timer.Start(1.5, function()
        pcall(function()
            local me = _G.RoleManager and _G.RoleManager.me
            if me and me.SetAutoFight then
                me:SetAutoFight(_G.AutoFightStrKey and _G.AutoFightStrKey.AutoFight or "AutoFight")
            end
            if _G.QiJiHelperData and _G.QiJiHelperData.SetAutoFightData then
                _G.QiJiHelperData.SetAutoFightData(true)
            end
        end)

        Timer.Start(2.0, function()
            Log("[Luyện Cấp] : Nhân vật đã vào trạng thái tự động đánh quái ổn định tại bãi farm!", true)
            SaveOutput()
            if onFinished then
                onFinished()
            else
                SwitchToNextRoleOrAccount()
            end
        end)
    end)
end
_G.TeleportToTrainMapAndFarm = TeleportToTrainMapAndFarm

-- =========================================================================
-- [MOD FEATURE]: 10. TỰ ĐỘNG PHÂN BỔ ĐIỂM TIỀM NĂNG THEO MỐC LEVEL (TRƯỚC LV120: 70% TRÍ LỰC / 30% NHANH NHẸN | TỪ LV120+: 50/50)
-- Mô tả: Chia đều 50% điểm tiềm năng vào Nhanh Nhẹn (Agility) và 50% vào Trí Lực (Energy).
-- =========================================================================
local function AutoAddAttributePoints()
    pcall(function()
        local viewAttr = (QuickFind and QuickFind.LuaMainPlayerViewAttrData and QuickFind.LuaMainPlayerViewAttrData())
        local validPoints = (viewAttr and viewAttr.validAttributePoint) or (ViewData and ViewData.meData and ViewData.meData.validAttributePoint) or 0
        if not validPoints or validPoints <= 0 then return end

        local career = (viewAttr and viewAttr.career) or (ViewData and ViewData.meData and ViewData.meData.career) or 13
        local basicCareer = 13
        if RoleUtility and RoleUtility.GetBasicCareer then
            basicCareer = RoleUtility.GetBasicCareer(career)
        else
            basicCareer = tonumber(string.sub(tostring(career), -2)) or 13
        end

        local attrMap = {}
        if basicCareer == 13 or basicCareer == 23 or basicCareer == 33 or basicCareer == 43 then
            -- Cung Thủ (Archer): 80% Thân Pháp (Agility), 20% Sức Mạnh (Strength)
            local strPts = math.floor(validPoints * 0.2)
            local agiPts = validPoints - strPts
            if strPts > 0 then attrMap[EAttributeType.strength] = strPts end
            if agiPts > 0 then attrMap[EAttributeType.agility] = agiPts end
        elseif basicCareer == 14 or basicCareer == 24 or basicCareer == 34 or basicCareer == 44 then
            -- Ma Kỵ Sĩ (SpellSword): 60% Sức Mạnh (Strength), 40% Thân Pháp (Agility)
            local agiPts = math.floor(validPoints * 0.4)
            local strPts = validPoints - agiPts
            if strPts > 0 then attrMap[EAttributeType.strength] = strPts end
            if agiPts > 0 then attrMap[EAttributeType.agility] = agiPts end
        elseif basicCareer == 12 or basicCareer == 22 or basicCareer == 32 or basicCareer == 42 then
            -- Pháp Sư (DW): 80% Năng Lượng (Energy), 20% Thân Pháp (Agility)
            local agiPts = math.floor(validPoints * 0.2)
            local enePts = validPoints - agiPts
            if enePts > 0 then attrMap[EAttributeType.energy] = enePts end
            if agiPts > 0 then attrMap[EAttributeType.agility] = agiPts end
        else
            -- Chiến Binh (DK) / Khác: 70% Sức Mạnh (Strength), 30% Thân Pháp (Agility)
            local agiPts = math.floor(validPoints * 0.3)
            local strPts = validPoints - agiPts
            if strPts > 0 then attrMap[EAttributeType.strength] = strPts end
            if agiPts > 0 then attrMap[EAttributeType.agility] = agiPts end
        end

        -- =========================================================================
        -- [MOD FEATURE]: CỘNG ĐIỂM TIỀM NĂNG 50/50 (50% NHANH NHẸN + 50% TRÍ LỰC)
        -- =========================================================================
        -- [MOD FEATURE]: CỘNG ĐIỂM TIỀM NĂNG (TRƯỚC LV 120: 70% TRÍ LỰC + 30% NHANH NHẸN | TỪ LV 120+: 50% TRÍ LỰC + 50% NHANH NHẸN)
        local pMe = _G.RoleManager and _G.RoleManager.me
        local curLvl = (_G.GetAccuratePlayerLevel and _G.GetAccuratePlayerLevel())
            or tonumber((viewAttr and viewAttr.level) or (ViewData and ViewData.meData and ViewData.meData.level) or (pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or 1) or 1
        local agiRatio = (curLvl < 120) and 0.3 or 0.5
        local ratioLabel = (curLvl < 120) and "7/3 (70% Trí Lực - 30% Nhanh Nhẹn)" or "50/50"
        local agiPts50 = math.floor(validPoints * agiRatio)
        local enePts50 = validPoints - agiPts50
        attrMap = {}
        if agiPts50 > 0 then attrMap[EAttributeType.agility] = agiPts50 end
        if enePts50 > 0 then attrMap[EAttributeType.energy] = enePts50 end

        if MeController and MeController.ReqAttributeModify then
            MeController.ReqAttributeModify(attrMap)
        else
            local req = {}
            for k, v in pairs(attrMap) do
                table.insert(req, {choose = k, num = v})
            end
            if NetManager and NetManager.Send and RoleMessage and RoleMessage.ReqAttributeModify then
                NetManager.Send(RoleMessage.ReqAttributeModify, {modify = req})
            end
        end

        Log(string.format("-> [TĂNG ĐIỂM %s | LV %d] Đã tự động phân bổ %d điểm tiềm năng (Trí Lực: +%d | Nhanh Nhẹn: +%d) cho Class %s!", ratioLabel, curLvl, validPoints, enePts50, agiPts50, tostring(career)))
        SaveOutput()

        -- Đóng popup gợi ý tăng điểm nếu đang hiện
        if UIManager and UIManager.IsVisible then
            if UIID and UIID.AttributeAddTipsUI and UIManager.IsVisible(UIID.AttributeAddTipsUI) then
                UIManager.Hide(UIID.AttributeAddTipsUI)
            end
            if UIID and UIID.Role_AttributeUI and UIManager.IsVisible(UIID.Role_AttributeUI) then
                UIManager.Hide(UIID.Role_AttributeUI)
            end
        end
    end)
end

-- =========================================================================
-- [HỖ TRỢ]: KIỂM TRA & SỬ DỤNG SÁCH KỸ NĂNG CHUẨN XÁC THEO NGHỀ
-- =========================================================================
local function IsItemUsableSkillBook(item)
    if not item or not item.id or not item.tblItem then
        return false
    end

    local tblItem = item.tblItem
    local itemId = item.itemId or tblItem.id or 0
    local itemType = tblItem.type or 0
    local itemName = tostring(tblItem.name or item.name or "")

    -- A. TUYỆT ĐỐI LOẠI BỎ TRANG BỊ (EQUIPMENT)
    if itemType == 2 or (item.tblEquip ~= nil) or (item.isEquip == true) then
        return false
    end
    if _G.EItemType and _G.EItemType.Equipe and itemType == _G.EItemType.Equipe then
        return false
    end
    if _G.ItemUtility and _G.ItemUtility.IsEquipType and _G.ItemUtility.IsEquipType(itemType) then
        return false
    end
    if _G.ClientTable and _G.ClientTable.cfg_Item_equipManager and _G.ClientTable.cfg_Item_equipManager:TryGetValue(itemId) ~= nil then
        return false
    end

    -- Blacklist từ khóa trang bị & khiên
    local equipBlacklist = { "Khiên", "Kiếm", "Cung", "Nỏ", "Gậy", "Trượng", "Áo", "Quần", "Mũ", "Tay", "Giày", "Nhẫn", "Dây Chuyền", "Cánh", "Hộ Thủ", "Hộ Thân" }
    for _, kw in ipairs(equipBlacklist) do
        if string.find(itemName, kw) then
            return false
        end
    end

    -- B. TUYỆT ĐỐI LOẠI BỎ NGUYÊN LIỆU PHỤ BẢN / VÉ / ĐÁ CƯỜNG HÓA / HUỲNH QUANG
    local materialBlacklist = { "Huyết Linh", "Quỷ Vương", "Quảng Trường", "Vé", "Mảnh", "Huỳnh Quang", "Lông Vũ", "Cường Hóa", "Thuốc", "Bình", "Rương", "Huy Chương", "Quỷ Giác", "Mắt Quỷ", "Linh Hồn" }
    for _, kw in ipairs(materialBlacklist) do
        if string.find(itemName, kw) then
            return false
        end
    end

    -- C. Kiểm tra có đúng là Sách Kỹ Năng không:
    -- Trong MU Strongest/Origin: EItemType.SkillBook == 4 (hoặc itemType == 4)
    -- Dải ID sách kỹ năng: 53000000 .. 53999999
    -- Hoặc kỹ năng tân thủ cụ thể: "Tên Đa Trùng", "Sóng Rồng", "Chém Xoáy", "Liệt Quang"
    local isSkillBook = false
    if _G.EItemType and _G.EItemType.SkillBook and itemType == _G.EItemType.SkillBook then
        isSkillBook = true
    elseif itemType == 4 then
        isSkillBook = true
    elseif itemId >= 53000000 and itemId <= 53999999 then
        isSkillBook = true
    elseif string.find(itemName, "Tên Đa Trùng") or string.find(itemName, "Sóng Rồng") 
        or string.find(itemName, "Chém Xoáy") or string.find(itemName, "Liệt Quang Thiểm") then
        isSkillBook = true
    end

    if not isSkillBook then
        return false
    end

    -- D. KIỂM TRA NGHỀ NGHIỆP PHÙ HỢP (CAREER JUDGE)
    if tblItem.career and tblItem.career ~= "0" and tostring(tblItem.career) ~= "0" then
        local myCareer = 0
        pcall(function()
            if _G.QuickFind and _G.QuickFind.LuaMainPlayerViewAttrData then
                myCareer = _G.QuickFind.LuaMainPlayerViewAttrData().career or 0
            elseif _G.ViewData and _G.ViewData.meData then
                myCareer = _G.ViewData.meData.career or 0
            elseif _G.RoleManager and _G.RoleManager.me then
                myCareer = _G.RoleManager.me.career or 0
            end
        end)

        if myCareer and myCareer > 0 then
            local careerMatches = false
            local reqCareers = string.split(tostring(tblItem.career), "#")
            for _, cStr in pairs(reqCareers) do
                local cNum = tonumber(cStr)
                if cNum and cNum > 0 then
                    if _G.RoleUtility and _G.RoleUtility.CareerJudge then
                        if _G.RoleUtility.CareerJudge(myCareer, cNum) then
                            careerMatches = true
                            break
                        end
                    else
                        local myBasic = (_G.RoleUtility and _G.RoleUtility.GetBasicCareer and _G.RoleUtility.GetBasicCareer(myCareer)) or (myCareer % 10)
                        local targetBasic = (_G.RoleUtility and _G.RoleUtility.GetBasicCareer and _G.RoleUtility.GetBasicCareer(cNum)) or (cNum % 10)
                        if myBasic == targetBasic then
                            careerMatches = true
                            break
                        end
                    end
                end
            end
            if not careerMatches then
                return false
            end
        end
    end

    return true
end

-- =========================================================================
-- 11. TỰ ĐỘNG GIẢI QUYẾT CÁC NHIỆM VỤ ĐẶC BIỆT / HƯỚNG DẪN TÂN THỦ
-- =========================================================================
local function SolveNewbieSpecialTasks()
    pcall(function()
        -- 1. Xử lý Nhiệm vụ Mua Kỹ Năng / Cửa hàng Shop đang mở (Shop Vàng -> Kỹ Năng Mạnh)
        if _G.UIManager and _G.UIManager.IsVisible then
            -- A. Nếu Shop đang mở (Shop_ShopUI)
            if _G.UIID and _G.UIID.Shop and _G.UIManager.IsVisible(_G.UIID.Shop) then
                local shopUI = _G.UIManager.GetUiByName(_G.UIID.Shop)
                local goodId = nil

                if shopUI then
                    -- 1. Tìm trong args nếu game truyền subPosition hoặc itemBuyID
                    if shopUI.args and (shopUI.args.subPosition or shopUI.args.itemBuyID) then
                        goodId = shopUI.args.subPosition or shopUI.args.itemBuyID
                    end

                    -- 2. Tìm trong danh sách items đang hiển thị trong Shop
                    if not goodId and shopUI.shopCtrTbl and shopUI.shopCtrTbl.items then
                        for _, itemCtr in pairs(shopUI.shopCtrTbl.items) do
                            if itemCtr and itemCtr.buyCtr and itemCtr.buyCtr.shop then
                                local s = itemCtr.buyCtr.shop
                                local isRec = (s.recommend == 1)
                                if itemCtr.img_is_recommend and itemCtr.img_is_recommend.gameObject and itemCtr.img_is_recommend.gameObject.activeSelf then
                                    isRec = true
                                end
                                if itemCtr.eff_UI_annuikuang and itemCtr.eff_UI_annuikuang.gameObject and itemCtr.eff_UI_annuikuang.gameObject.activeSelf then
                                    isRec = true
                                end
                                if isRec then
                                    goodId = s.id
                                    if shopUI.BuyBtnOnClick then
                                        pcall(function() shopUI:BuyBtnOnClick(itemCtr.buyCtr) end)
                                    end
                                    break
                                end
                            end
                        end
                        -- Fallback: Lấy item đầu tiên nếu đang ở đúng tab kỹ năng
                        if not goodId and #shopUI.shopCtrTbl.items > 0 and shopUI.shopCtrTbl.items[1].buyCtr and shopUI.shopCtrTbl.items[1].buyCtr.shop then
                            goodId = shopUI.shopCtrTbl.items[1].buyCtr.shop.id
                            if shopUI.BuyBtnOnClick then
                                pcall(function() shopUI:BuyBtnOnClick(shopUI.shopCtrTbl.items[1].buyCtr) end)
                            end
                        end
                    end
                end

                -- Gửi lệnh mua item/kỹ năng ngay lập tức
                if goodId then
                    if _G.networkRequest and _G.networkRequest.ReqBuy then
                        _G.networkRequest.ReqBuy(goodId, 1)
                    elseif _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                        _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, { goodId = goodId, buyCount = 1 })
                    end
                    Log(string.format("-> [AUTO SHOP]: Đã tự động MUA KỸ NĂNG/VẬT PHẨM (goodId: %s)!", tostring(goodId)), true)
                    SaveOutput()
                end

                -- Đóng giao diện Shop & Tips sau khi mua
                pcall(function()
                    _G.UIManager.Hide(_G.UIID.Shop)
                    if _G.UIID.ItemTipUI and _G.UIManager.IsVisible(_G.UIID.ItemTipUI) then
                        _G.UIManager.Hide(_G.UIID.ItemTipUI)
                    end
                    if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.TargetAvatar and _G.RoleManager.me.TargetAvatar.RoleType == _G.ERoleType.NPC then
                        _G.RoleManager.me.TargetAvatar:OnCancelTouch()
                    end
                end)
            end

            -- A2. Nếu có popup xác nhận mua Shop (Shop_BuyUI)
            if _G.UIID and _G.UIID.ShopBuyUI and _G.UIManager.IsVisible(_G.UIID.ShopBuyUI) then
                local buyUI = _G.UIManager.GetUiByName(_G.UIID.ShopBuyUI)
                if buyUI then
                    Log("-> [AUTO SHOP]: Phát hiện popup xác nhận ShopBuyUI -> Tự động xác nhận Mua!", true)
                    if buyUI.btn_comfirmOnClick and buyUI.btn_comfirm then
                        pcall(function() buyUI:btn_comfirmOnClick(buyUI.btn_comfirm) end)
                    elseif buyUI.args and buyUI.args.shopInfo and buyUI.args.shopInfo.id then
                        pcall(function() _G.networkRequest.ReqBuy(buyUI.args.shopInfo.id, 1) end)
                    end
                    pcall(function() _G.UIManager.Hide(_G.UIID.ShopBuyUI) end)
                end
            end

            -- B. Nếu có popup gợi ý mua kỹ năng (ShopSkill_TIpsUI)
            if _G.UIID and _G.UIID.ShopSkillTIpsUI and _G.UIManager.IsVisible(_G.UIID.ShopSkillTIpsUI) then
                local tipUI = _G.UIManager.GetUiByName(_G.UIID.ShopSkillTIpsUI)
                if tipUI and tipUI.btn_goBuyOnClick then
                    tipUI:btn_goBuyOnClick()
                else
                    _G.UIManager.Hide(_G.UIID.ShopSkillTIpsUI)
                end
            end

            -- C. Nếu có popup dùng nhanh (AuctionTIpsUI)
            if _G.UIID and _G.UIID.AuctionTIpsUI and _G.UIManager.IsVisible(_G.UIID.AuctionTIpsUI) then
                local aucUI = _G.UIManager.GetUiByName(_G.UIID.AuctionTIpsUI)
                if aucUI and aucUI.btn_quickAuctionOnClick and aucUI.btn_quickAuction then
                    aucUI:btn_quickAuctionOnClick(aucUI.btn_quickAuction)
                elseif aucUI and aucUI.Btn_quickAuction then
                    aucUI:Btn_quickAuction()
                else
                    _G.UIManager.Hide(_G.UIID.AuctionTIpsUI)
                end
            end

            -- D. Nếu có popup mặc đồ nhanh (EquipTIpsUI)
            if _G.UIID and _G.UIID.EquipTIpsUI and _G.UIManager.IsVisible(_G.UIID.EquipTIpsUI) then
                local eqUI = _G.UIManager.GetUiByName(_G.UIID.EquipTIpsUI)
                if eqUI and eqUI.Btn_quickequip then
                    eqUI:Btn_quickequip()
                else
                    _G.UIManager.Hide(_G.UIID.EquipTIpsUI)
                end
            end

            -- D2. NẾU CÓ POPUP CHUYỂN TRANG BỊ / KẾ THỪA CƯỜNG HÓA (Equip_ZhuanyiFastUI) -> TỰ ĐỘNG CHUYỂN NHANH
            if _G.UIID and _G.UIID.Equip_ZhuanyiFastUI and _G.UIManager.IsVisible(_G.UIID.Equip_ZhuanyiFastUI) then
                local fastUI = _G.UIManager.GetUiByName(_G.UIID.Equip_ZhuanyiFastUI)
                if fastUI then
                    Log("-> [AUTO CHUYỂN TRANG BỊ]: Phát hiện popup Kế thừa cường hóa -> Tự động xác nhận Chuyển Nhanh!", true)
                    pcall(function()
                        if _G.PlayerPrefs and _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.id then
                            _G.PlayerPrefs.SetString(tostring(_G.RoleManager.me.id), "noFirst")
                        end
                        if fastUI.btn_confirmOnClick and fastUI.btn_confirm then
                            fastUI:btn_confirmOnClick(fastUI.btn_confirm)
                        end
                        if _G.UIManager.IsVisible(_G.UIID.Equip_ZhuanyiFastUI) then
                            _G.UIManager.Hide(_G.UIID.Equip_ZhuanyiFastUI)
                        end
                    end)
                    SaveOutput()
                end
            end

            -- E. Tự động đóng giao diện Túi Đồ / Thu Hồi / Shop nếu đang mở che màn hình
            if _G.UIID and _G.UIID.BagSellInfoUI and _G.UIManager.IsVisible(_G.UIID.BagSellInfoUI) then
                pcall(function() _G.UIManager.Hide(_G.UIID.BagSellInfoUI) end)
            end
            if _G.UIID and _G.UIID.NewBagInfoUI and _G.UIManager.IsVisible(_G.UIID.NewBagInfoUI) then
                pcall(function() _G.UIManager.Hide(_G.UIID.NewBagInfoUI) end)
            end
            if _G.UIID and _G.UIID.Bag_3DBagInfoUI and _G.UIManager.IsVisible(_G.UIID.Bag_3DBagInfoUI) then
                pcall(function() _G.UIManager.Hide(_G.UIID.Bag_3DBagInfoUI) end)
            end
            if _G.UIID and _G.UIID.BagShopInfoUI and _G.UIManager.IsVisible(_G.UIID.BagShopInfoUI) then
                pcall(function() _G.UIManager.Hide(_G.UIID.BagShopInfoUI) end)
            end
            if _G.UIID and _G.UIID.Shop_ShopUI and _G.UIManager.IsVisible(_G.UIID.Shop_ShopUI) then
                pcall(function() _G.UIManager.Hide(_G.UIID.Shop_ShopUI) end)
            end
            if _G.UIID and _G.UIID.PromptTipUI and _G.UIManager.IsVisible(_G.UIID.PromptTipUI) then
                local promptUI = _G.UIManager.GetUiByName(_G.UIID.PromptTipUI)
                if promptUI and promptUI.btn_okOnClick and promptUI.btn_ok then
                    pcall(function() promptUI:btn_okOnClick(promptUI.btn_ok) end)
                end
            end

            -- F. TỰ ĐỘNG NHẬN THƯỞNG / NỘP NHIỆM VỤ KHI CÓ POPUP TASKINFOUI
            if _G.UIID and _G.UIID.TaskInfoUI and _G.UIManager.IsVisible(_G.UIID.TaskInfoUI) then
                local taskInfoUI = _G.UIManager.GetUiByName(_G.UIID.TaskInfoUI)
                if taskInfoUI then
                    local targetTaskId = nil
                    if taskInfoUI.args then
                        targetTaskId = taskInfoUI.args.taskId or (taskInfoUI.args.GetId and taskInfoUI.args:GetId())
                    end
                    if not targetTaskId and _G.TaskController and _G.TaskController.curTask then
                        targetTaskId = _G.TaskController.curTask.taskId or (_G.TaskController.curTask.GetId and _G.TaskController.curTask:GetId())
                    end
                    if not targetTaskId and _G.TaskData and _G.TaskData.GetOrderMainTask then
                        local mTask = _G.TaskData.GetOrderMainTask()
                        if mTask then targetTaskId = mTask.taskId or (mTask.GetId and mTask:GetId()) end
                    end

                    if IsTaskBlockedFromAutoClaim(targetTaskId, taskInfoUI.args) then
                        pcall(function()
                            local curS = taskInfoUI.args and taskInfoUI.args.GetState and taskInfoUI.args:GetState()
                            if curS == (_G.TaskStateType and _G.TaskStateType.Acceptable or 0) and taskInfoUI.btn_acceptOnClick then
                                taskInfoUI:btn_acceptOnClick(taskInfoUI.btn_accept)
                            end
                            if taskInfoUI.TaskChangeClose then taskInfoUI:TaskChangeClose() end
                            _G.UIManager.Hide(_G.UIID.TaskInfoUI)
                        end)
                        targetTaskId = nil
                    else
                        Log(string.format("-> [AUTO TASK]: Phát hiện popup TaskInfoUI (Task ID: %s) -> Tự động nộp / nhận thưởng!", tostring(targetTaskId)), true)
                    end

                    -- 1. Gửi trực tiếp toàn bộ các gói và event nộp/nhận thưởng lên Server
                    if targetTaskId then
                        pcall(function()
                            if _G.networkRequest then
                                if _G.networkRequest.ReqCompleteTask then _G.networkRequest.ReqCompleteTask(targetTaskId) end
                                if _G.networkRequest.ReqSubmitTask then _G.networkRequest.ReqSubmitTask(targetTaskId) end
                            end
                            if _G.NetManager and _G.TaskMessage then
                                if _G.TaskMessage.ReqCompleteTask then _G.NetManager.Send(_G.TaskMessage.ReqCompleteTask, { taskId = targetTaskId, id = targetTaskId }) end
                                if _G.TaskMessage.ReqSubmitTask and not (_G.Mod_BugQuestActive and (tonumber(targetTaskId) == 3103 or tonumber(targetTaskId) == 20006 or tonumber(targetTaskId) == 5024)) then _G.NetManager.Send(_G.TaskMessage.ReqSubmitTask, { taskId = targetTaskId, id = targetTaskId }) end
                            end
                            if _G.EventManager and _G.Event then
                                if _G.Event.Task_BtnRewardClick then _G.EventManager.Dispatch(_G.Event.Task_BtnRewardClick, targetTaskId) end
                                if _G.Event.Task_BtnSubmitClick then _G.EventManager.Dispatch(_G.Event.Task_BtnSubmitClick, targetTaskId) end
                            end
                        end)
                    end

                    -- 2. Kích hoạt các callback UI
                    pcall(function()
                        if targetTaskId and taskInfoUI.btn_rewardOnClick then taskInfoUI:btn_rewardOnClick(taskInfoUI.btn_reward) end
                    end)
                    pcall(function()
                        if targetTaskId and taskInfoUI.btn_submitOnClick then taskInfoUI:btn_submitOnClick(taskInfoUI.btn_submit) end
                    end)
                    pcall(function()
                        if taskInfoUI.btn_acceptOnClick then taskInfoUI:btn_acceptOnClick(taskInfoUI.btn_accept) end
                    end)
                    pcall(function()
                        if taskInfoUI.TaskChangeClose then taskInfoUI:TaskChangeClose() end
                        _G.UIManager.Hide(_G.UIID.TaskInfoUI)
                    end)
                end
            end

            -- G2. Giao diện Học Kỹ Năng (Skill_SkillInfoUI & Skill_SkillUI)
            if _G.UIID and _G.UIID.Skill_SkillInfoUI and _G.UIManager.IsVisible(_G.UIID.Skill_SkillInfoUI) then
                local skInfoUI = _G.UIManager.GetUiByName(_G.UIID.Skill_SkillInfoUI)
                if skInfoUI then
                    Log("-> [AUTO SKILL]: Phát hiện popup SkillInfoUI -> Kích hoạt Học Kỹ Năng!", true)
                    pcall(function()
                        if skInfoUI.Button_UpSkillOnClick then skInfoUI:Button_UpSkillOnClick(skInfoUI.btn_upSkill) end
                    end)
                    pcall(function()
                        if skInfoUI.Button_GetSkillOnClick then skInfoUI:Button_GetSkillOnClick(skInfoUI.btn_getSkill) end
                    end)
                    pcall(function()
                        if skInfoUI.skillData and skInfoUI.skillData.id then
                            if _G.SkillController and _G.SkillController.OnReqLearnSkill then
                                _G.SkillController.OnReqLearnSkill(nil, skInfoUI.skillData.id)
                            end
                            if _G.networkRequest and _G.networkRequest.ReqLearnSkill then
                                _G.networkRequest.ReqLearnSkill(skInfoUI.skillData.id)
                            end
                            if _G.NetManager and _G.SkillMessage and _G.SkillMessage.ReqLearnSkill then
                                _G.NetManager.Send(_G.SkillMessage.ReqLearnSkill, { skillId = skInfoUI.skillData.id })
                            end
                        end
                    end)
                    pcall(function() _G.UIManager.Hide(_G.UIID.Skill_SkillInfoUI) end)
                end
            end
            if _G.UIID and _G.UIID.SkillUI and _G.UIManager.IsVisible(_G.UIID.SkillUI) then
                local skUI = _G.UIManager.GetUiByName(_G.UIID.SkillUI)
                if skUI and skUI.Button_CloseOnClick then
                    pcall(function() skUI:Button_CloseOnClick() end)
                end
            end

            -- G. Popup chuyển chức Task_TransferUI
            if _G.UIID and _G.UIID.Task_TransferUI and _G.UIManager.IsVisible(_G.UIID.Task_TransferUI) then
                local trUI = _G.UIManager.GetUiByName(_G.UIID.Task_TransferUI)
                if trUI and trUI.btn_submitOnClick and trUI.btn_submit then
                    pcall(function() trUI:btn_submitOnClick(trUI.btn_submit) end)
                end
            end

            -- H. Popup trả thưởng đặc biệt Task_TaskReward / Task_TaskStart
            if _G.UIID and _G.UIID.Task_TaskReward and _G.UIManager.IsVisible(_G.UIID.Task_TaskReward) then
                local rUI = _G.UIManager.GetUiByName(_G.UIID.Task_TaskReward)
                if rUI then
                    pcall(function()
                        if rUI.monsterList then
                            for mId, _ in pairs(rUI.monsterList) do
                                if _G.TaskController and _G.TaskController.TaskUISubmit then
                                    _G.TaskController.TaskUISubmit(nil, mId)
                                end
                            end
                        end
                        if rUI.btn_closeOnClick then rUI:btn_closeOnClick() else _G.UIManager.Hide(_G.UIID.Task_TaskReward) end
                    end)
                end
            end
            if _G.UIID and _G.UIID.Task_TaskStart and _G.UIManager.IsVisible(_G.UIID.Task_TaskStart) then
                local sUI = _G.UIManager.GetUiByName(_G.UIID.Task_TaskStart)
                if sUI then
                    pcall(function()
                        if sUI.btn_closeOnClick then sUI:btn_closeOnClick() else _G.UIManager.Hide(_G.UIID.Task_TaskStart) end
                    end)
                end
            end

            -- I. Nếu có hội thoại NPC (Dialogue_DialogueUI) -> Nhấp nút tiếp tục thay vì hủy
            if _G.UIID and _G.UIID.Dialogue_DialogueUI and _G.UIManager.IsVisible(_G.UIID.Dialogue_DialogueUI) then
                local dUI = _G.UIManager.GetUiByName(_G.UIID.Dialogue_DialogueUI)
                if dUI and dUI.btn_enterOnClick and dUI.btn_enter then
                    pcall(function() dUI:btn_enterOnClick(dUI.btn_enter) end)
                elseif dUI and dUI.ClosePanel then
                    pcall(function() dUI:ClosePanel() end)
                end
            end
            if _G.UIID and _G.UIID.DialogUI and _G.UIManager.IsVisible(_G.UIID.DialogUI) then
                local comUI = _G.UIManager.GetUiByName(_G.UIID.DialogUI)
                if comUI and comUI.BtnCloseOnClick and comUI.BtnClose then
                    pcall(function() comUI:BtnCloseOnClick(comUI.BtnClose) end)
                else
                    _G.UIManager.Hide(_G.UIID.DialogUI)
                end
            end
        end

        -- 2. Tự động kiểm tra và học/dùng các sách kỹ năng trong túi đồ chuẩn xác theo nghề
        _G.Bot_SkillCooldownDic = _G.Bot_SkillCooldownDic or {}
        pcall(function()
            if _G.BagInfoData and _G.BagInfoData.GetTotalBag then
                local bag = _G.BagInfoData.GetTotalBag()
                if bag then
                    local nowSec = os.time()
                    for _, item in pairs(bag) do
                        if IsItemUsableSkillBook(item) then
                            local itKey = tostring(item.id or item.itemId)
                            local lastTry = _G.Bot_SkillCooldownDic[itKey] or 0
                            if nowSec - lastTry >= 10 then
                                _G.Bot_SkillCooldownDic[itKey] = nowSec
                                local itemName = tostring(item.tblItem.name or item.name or "Kỹ Năng")
                                Log(string.format("-> [HỌC KỸ NĂNG]: Tự động dùng sách kỹ năng: %s (ID: %s)!", itemName, tostring(item.id)), true)
                                if _G.networkRequest and _G.networkRequest.ReqUseItem then
                                    _G.networkRequest.ReqUseItem(1, item.id)
                                elseif _G.BagInfoController and _G.BagInfoController.UseItemReq then
                                    _G.BagInfoController.UseItemReq(1, item.id, nil, item.itemId)
                                elseif _G.NetManager and _G.BagMessage and _G.BagMessage.ReqUseItem then
                                    _G.NetManager.Send(_G.BagMessage.ReqUseItem, { itemId = item.id, count = 1, clientParams = {} })
                                end
                            end
                        end
                    end
                end
            end
        end)

        -- 3. Tự động mặc trang bị nếu có trong túi
        pcall(function()
            if _G.RoleEquipUtility and _G.RoleEquipUtility.AutoWearAll then
                _G.RoleEquipUtility.AutoWearAll()
            end
        end)

        -- 4. Tự động kiểm tra và giải quyết Nhiệm Vụ Nhánh & Nhiệm Vụ Thưởng
        if SolveBranchAndRewardsTasks then
            SolveBranchAndRewardsTasks()
        end
    end)
end

-- =========================================================================
-- [HỖ TRỢ]: TỰ ĐỘNG GIẢI QUYẾT NHIỆM VỤ NHÁNH & NHIỆM VỤ THƯỞNG (BRANCH & REWARDS QUESTS)
-- =========================================================================
SolveBranchAndRewardsTasks = function()
    pcall(function()
        if not _G.TaskData then return end

        -- 1. Quét danh sách Nhiệm Vụ Nhánh (Branch Tasks - Mặc đủ Bộ Mây, Bộ Da, v.v.)
        local branchList = _G.TaskData.GetBranchTask and _G.TaskData.GetBranchTask()
        if branchList and #branchList > 0 then
            for _, bTask in ipairs(branchList) do
                if bTask then
                    local bId = bTask.taskId or (bTask.GetId and bTask:GetId()) or 0
                    local bState = (bTask.GetState and bTask:GetState()) or bTask.state or 0
                    local bName = (bTask.GetName and bTask:GetName()) or ("Branch_" .. tostring(bId))

                    -- A. Đã Hoàn Thành (State Completed: 2 hoặc 3) -> Nộp và nhận thưởng ngay
                    if (bState == (_G.TaskStateType and _G.TaskStateType.Completed or 2) or bState == 2 or bState == 3) and not IsTaskBlockedFromAutoClaim(bId, bTask) then
                        Log(string.format("-> [NHIỆM VỤ NHÁNH]: Đã xong nhiệm vụ [%s] \"%s\" -> Nộp và nhận thưởng!", tostring(bId), tostring(bName)), true)
                        pcall(function()
                            if _G.networkRequest then
                                if _G.networkRequest.ReqCompleteTask then _G.networkRequest.ReqCompleteTask(bId) end
                                if _G.networkRequest.ReqSubmitTask then _G.networkRequest.ReqSubmitTask(bId) end
                            end
                            if _G.NetManager and _G.TaskMessage then
                                if _G.TaskMessage.ReqCompleteTask then _G.NetManager.Send(_G.TaskMessage.ReqCompleteTask, { taskId = bId, id = bId }) end
                                if _G.TaskMessage.ReqSubmitTask then _G.NetManager.Send(_G.TaskMessage.ReqSubmitTask, { taskId = bId, id = bId }) end
                            end
                            if _G.EventManager and _G.Event then
                                if _G.Event.Task_BtnRewardClick then _G.EventManager.Dispatch(_G.Event.Task_BtnRewardClick, bId) end
                                if _G.Event.Task_BtnSubmitClick then _G.EventManager.Dispatch(_G.Event.Task_BtnSubmitClick, bId) end
                            end
                        end)
                        SaveOutput()

                    -- B. Có thể nhận (State Acceptable: 0 hoặc 1) -> Nhận nhiệm vụ
                    elseif bState == (_G.TaskStateType and _G.TaskStateType.Acceptable or 0) or bState == 0 then
                        pcall(function()
                            if _G.networkRequest and _G.networkRequest.ReqAcceptTask then _G.networkRequest.ReqAcceptTask(bId) end
                            if _G.NetManager and _G.TaskMessage and _G.TaskMessage.ReqAcceptTask then _G.NetManager.Send(_G.TaskMessage.ReqAcceptTask, { taskId = bId, id = bId }) end
                            if _G.EventManager and _G.Event and _G.Event.Task_BtnAcceptClick then _G.EventManager.Dispatch(_G.Event.Task_BtnAcceptClick, bId) end
                        end)

                    -- C. Đang tiến hành -> Nếu là nhiệm vụ mặc trang bị (Bộ Mây / Bộ Da...), tự động mặc đồ
                    elseif (bState == 1 or bState == (_G.TaskStateType and _G.TaskStateType.Accept or 1)) and not IsTaskBlockedFromAutoClaim(bId, bTask) then
                        if string.find(string.lower(bName), "mặc") or string.find(string.lower(bName), "bộ mây") or string.find(string.lower(bName), "bộ da") then
                            pcall(function()
                                if _G.RoleEquipUtility and _G.RoleEquipUtility.AutoWearAll then
                                    _G.RoleEquipUtility.AutoWearAll()
                                end
                            end)
                            pcall(function()
                                if _G.networkRequest and _G.networkRequest.ReqCompleteTask then
                                    _G.networkRequest.ReqCompleteTask(bId)
                                end
                            end)
                        end
                    end
                end
            end
        end

        -- 2. Quét danh sách Nhiệm Vụ Thưởng (Rewards Tasks)
        local rewardList = _G.TaskData.GetRewardsTask and _G.TaskData.GetRewardsTask()
        if rewardList and #rewardList > 0 then
            for _, rTask in ipairs(rewardList) do
                if rTask then
                    local rId = rTask.taskId or (rTask.GetId and rTask:GetId()) or 0
                    local rState = (rTask.GetState and rTask:GetState()) or rTask.state or 0
                    local rName = (rTask.GetName and rTask:GetName()) or ("Reward_" .. tostring(rId))
                    if (rState == (_G.TaskStateType and _G.TaskStateType.Completed or 2) or rState == 2 or rState == 3) and not IsTaskBlockedFromAutoClaim(rId, rTask) then
                        Log(string.format("-> [NHIỆM VỤ THƯỞNG]: Đã xong nhiệm vụ [%s] \"%s\" -> Nộp thưởng!", tostring(rId), tostring(rName)), true)
                        pcall(function()
                            if _G.networkRequest then
                                if _G.networkRequest.ReqCompleteTask then _G.networkRequest.ReqCompleteTask(rId) end
                                if _G.networkRequest.ReqSubmitTask then _G.networkRequest.ReqSubmitTask(rId) end
                            end
                            if _G.NetManager and _G.TaskMessage then
                                if _G.TaskMessage.ReqCompleteTask then _G.NetManager.Send(_G.TaskMessage.ReqCompleteTask, { taskId = rId, id = rId }) end
                                if _G.TaskMessage.ReqSubmitTask then _G.NetManager.Send(_G.TaskMessage.ReqSubmitTask, { taskId = rId, id = rId }) end
                            end
                        end)
                        SaveOutput()
                    end
                end
            end
        end
    end)
end
_G.SolveBranchAndRewardsTasks = SolveBranchAndRewardsTasks

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG NHẬP GIFTCODE & NHẬN HÒM THƯ (14 MÃ HOẠT ĐỘNG TỐT)
-- Mô tả: Danh sách 14 mã giftcode hợp lệ đã được User kiểm tra thực tế trên Server.
-- =========================================================================
local GIFT_CODES = {
    "MUVHNEWSV1", "MUVHNEWSV2", "MUVHNEWSV3", "MUVHNEWSV4", "MUVHNEWSV5", "MUVHNEWSV6",
    "MU6868", "MU2026", "FANMUVH11", "FCMUVH", "MUVHVIPPRO", "THGT88", "BB8888", "LBY888"
}

RunAutoGiftcode = function(onFinished)
    local codeResults = { success = {}, failed = {} }
    local curCodeChecking = nil
    local orig_Word_QuickMsg = _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg
    pcall(function()
        if _G.FloatingWordUtility and orig_Word_QuickMsg then
            _G.FloatingWordUtility.QuickMsg = function(msg, ...)
                pcall(function()
                    if curCodeChecking then
                        local mStr = tostring(msg or "")
                        if string.find(mStr, "thành công") or string.find(mStr, "Đổi thành công") or string.find(mStr, "thành") then
                            table.insert(codeResults.success, string.format("  + %s: %s", curCodeChecking, mStr))
                        else
                            table.insert(codeResults.failed, string.format("  - %s: %s", curCodeChecking, mStr))
                        end
                    end
                end)
                return orig_Word_QuickMsg(msg, ...)
            end
        end
    end)

    local function FinishAndReport()
        pcall(function()
            if _G.FloatingWordUtility and orig_Word_QuickMsg then
                _G.FloatingWordUtility.QuickMsg = orig_Word_QuickMsg
            end
        end)

        Log("=========================================================================", true)
        Log(string.format(">>> BÁO CÁO PHÂN LOẠI GIFTCODE (TỔNG: %d) <<<", #GIFT_CODES), true)
        Log(string.format("[MÃ DÙNG TỐT / CÒN HẠN (%d)]: ", #codeResults.success), true)
        for _, line in ipairs(codeResults.success) do
            Log(line, true)
        end
        Log(string.format("[MÃ HỎNG / HẾT HẠN / ĐÃ DÙNG (%d)]: ", #codeResults.failed), true)
        for _, line in ipairs(codeResults.failed) do
            Log(line, true)
        end
        Log("=========================================================================", true)
        SaveOutput()
        _G.AutoGiftCodeRunning = false
        if onFinished then
            pcall(function() onFinished() end)
        end
    end

    local function DoGiftCodeRoutine()
        local total = #GIFT_CODES
        Log(string.format("[GIFTCODE] Bắt đầu nhập %d mã Giftcode...", total), true)
        SaveOutput()

        for i, code in ipairs(GIFT_CODES) do
            curCodeChecking = code
            Log(string.format("[GIFTCODE] Đang nhập [%d/%d]: %s", i, total, code), true)
            pcall(function()
                if _G.NetManager and _G.BagMessage and _G.BagMessage.ReqUseCDKey then
                    _G.NetManager.Send(_G.BagMessage.ReqUseCDKey, { cdKey = code })
                elseif _G.networkRequest and _G.networkRequest.ReqUseCDKey then
                    _G.networkRequest.ReqUseCDKey(code)
                end
            end)
            SaveOutput()
            
            if Coroutine and Coroutine.Wait then 
                Coroutine.Wait(0.8) 
            end
        end
        curCodeChecking = nil

        Log("[GIFTCODE] Đã gửi xong tất cả mã code! Chờ 3s máy chủ gửi thư...", true)
        SaveOutput()
        if Coroutine and Coroutine.Wait then Coroutine.Wait(3.0) end

        Log("[GIFTCODE] Đang đồng bộ danh sách hòm thư...", true)
        SaveOutput()
        pcall(function()
            if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailList then
                _G.NetManager.Send(_G.MailMessage.ReqGetMailList, {})
            end
        end)

        if Coroutine and Coroutine.Wait then Coroutine.Wait(1.5) end

        Log("[GIFTCODE] Đang nhận tất cả quà đính kèm vào túi...", true)
        SaveOutput()
        pcall(function()
            if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailItems then
                _G.NetManager.Send(_G.MailMessage.ReqGetMailItems)
            end
        end)

        if Coroutine and Coroutine.Wait then Coroutine.Wait(1.5) end

        Log("=========================================================================")
        Log(">>> HOÀN TẤT NHẬP CODE & NHẬN QUÀ TÂN THỦ THÀNH CÔNG! <<<", true)
        Log("=========================================================================")
        FinishAndReport()
    end

    if Coroutine and Coroutine.Start then
        Coroutine.Start(DoGiftCodeRoutine)
    else
        local total = #GIFT_CODES
        local idx = 1
        Log(string.format("[GIFTCODE] Bắt đầu nhập %d mã Giftcode (Timer Mode)...", total), true)
        SaveOutput()

        local codeLoop = nil
        codeLoop = Timer.StartLoop(0.8, -1, function()
            if idx <= total then
                local code = GIFT_CODES[idx]
                curCodeChecking = code
                Log(string.format("[GIFTCODE] Đang nhập [%d/%d]: %s", idx, total, code), true)
                pcall(function()
                    if _G.NetManager and _G.BagMessage and _G.BagMessage.ReqUseCDKey then
                        _G.NetManager.Send(_G.BagMessage.ReqUseCDKey, { cdKey = code })
                    elseif _G.networkRequest and _G.networkRequest.ReqUseCDKey then
                        _G.networkRequest.ReqUseCDKey(code)
                    end
                end)
                SaveOutput()
                idx = idx + 1
            else
                curCodeChecking = nil
                if codeLoop then Timer.Stop(codeLoop) end
                Log("[GIFTCODE] Đã gửi xong tất cả mã code! Chờ 3s máy chủ gửi thư...", true)
                SaveOutput()
                Timer.Start(3.0, function()
                    Log("[GIFTCODE] Đang đồng bộ danh sách hòm thư...", true)
                    SaveOutput()
                    pcall(function()
                        if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailList then
                            _G.NetManager.Send(_G.MailMessage.ReqGetMailList, {})
                        end
                    end)
                    Timer.Start(1.5, function()
                        Log("[GIFTCODE] Đang nhận tất cả quà đính kèm vào túi...", true)
                        SaveOutput()
                        pcall(function()
                            if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailItems then
                                _G.NetManager.Send(_G.MailMessage.ReqGetMailItems)
                            end
                        end)
                        Timer.Start(1.5, function()
                            Log("=========================================================================")
                            Log(">>> HOÀN TẤT NHẬP CODE & NHẬN QUÀ TÂN THỦ THÀNH CÔNG! <<<", true)
                            Log("=========================================================================")
                            FinishAndReport()
                        end)
                    end)
                end)
            end
        end)
    end
end
_G.RunAutoGiftcode = RunAutoGiftcode

-- =========================================================================
-- =========================================================================
-- [MOD FEATURE]: TÍNH TOÁN CHỈ SỐ PHÒNG THỦ THỰC TẾ CỦA NHÂN VẬT (BASE DEFENSE)
-- =========================================================================
local function GetPlayerActualDefense()
    local myDef = 0
    pcall(function()
        if _G.QuickFind and _G.QuickFind.LuaMainPlayerData then
            local pData = _G.QuickFind.LuaMainPlayerData()
            if pData and pData.TryGetAttrValue then
                if _G.EAttributeType and _G.EAttributeType.monsterDamageAbsorptionShow then
                    myDef = pData:TryGetAttrValue(_G.EAttributeType.monsterDamageAbsorptionShow) or 0
                end
                if (not myDef or myDef <= 0) and _G.EAttributeType and _G.EAttributeType.monsterDamageAbsorption then
                    myDef = pData:TryGetAttrValue(_G.EAttributeType.monsterDamageAbsorption) or 0
                end
                if (not myDef or myDef <= 0) and _G.EAttributeType and _G.EAttributeType.defenseBase then
                    myDef = pData:TryGetAttrValue(_G.EAttributeType.defenseBase) or 0
                end
            end
        end
        if (not myDef or myDef <= 0) and _G.ViewData and _G.ViewData.meData and _G.ViewData.meData.GetAttribute then
            if _G.EAttributeType and _G.EAttributeType.monsterDamageAbsorptionShow then
                myDef = _G.ViewData.meData:GetAttribute(_G.EAttributeType.monsterDamageAbsorptionShow) or 0
            end
            if (not myDef or myDef <= 0) and _G.EAttributeType and _G.EAttributeType.defenseBase then
                myDef = _G.ViewData.meData:GetAttribute(_G.EAttributeType.defenseBase) or 0
            end
        end
        if (not myDef or myDef <= 0) and _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.data then
            local rData = _G.RoleManager.me.data
            if rData.GetAttribute and _G.EAttributeType and _G.EAttributeType.monsterDamageAbsorptionShow then
                myDef = rData:GetAttribute(_G.EAttributeType.monsterDamageAbsorptionShow) or 0
            elseif rData.GetAttribute and _G.EAttributeType and _G.EAttributeType.defenseBase then
                myDef = rData:GetAttribute(_G.EAttributeType.defenseBase) or 0
            elseif rData.attrData and rData.attrData.GetAttribute and _G.EAttributeType and _G.EAttributeType.defenseBase then
                myDef = rData.attrData:GetAttribute(_G.EAttributeType.defenseBase) or 0
            end
        end
        -- Fallback nếu defenseBase = 0 thì thử defenseShow
        if (not myDef or myDef <= 0) and _G.EAttributeType and _G.EAttributeType.defenseShow then
            if _G.QuickFind and _G.QuickFind.LuaMainPlayerData then
                local pData = _G.QuickFind.LuaMainPlayerData()
                if pData and pData.TryGetAttrValue then
                    myDef = pData:TryGetAttrValue(_G.EAttributeType.defenseShow) or 0
                end
            end
        end
    end)
    return tonumber(myDef) or 0
end
_G.GetPlayerActualDefense = GetPlayerActualDefense
_G.GetPlayerMonsterDefense = GetPlayerActualDefense

-- =========================================================================
-- [MOD FEATURE]: BẢNG THỦ ĐỀ CỬ CHUẨN CỦA GAME (CFG_ONHOOK_POINT_LIST)
-- =========================================================================
local MONSTER_LVL_TO_DEF_REQ = {
    [40] = 40, [45] = 55, [50] = 75, [60] = 80, [75] = 90, [90] = 105,
    [100] = 176, [110] = 201, [120] = 226, [130] = 252, [140] = 277, [145] = 302, [150] = 302,
    [160] = 320, [170] = 337, [180] = 355, [190] = 372, [195] = 390, [200] = 390,
    [210] = 414, [220] = 438, [230] = 461, [240] = 485, [245] = 509, [250] = 509,
    [260] = 580, [270] = 651, [280] = 721, [290] = 792, [295] = 863, [300] = 863,
    [310] = 1035, [320] = 1206, [330] = 1378, [340] = 1549, [345] = 1721, [350] = 1721,
    [360] = 2008, [370] = 2295, [380] = 2582, [390] = 2869, [395] = 3156, [400] = 2887,
    [450] = 4993, [500] = 7099, [550] = 9205, [600] = 11311, [700] = 12910, [800] = 13417,
    [850] = 16561, [900] = 19706, [950] = 22850, [1000] = 25995, [1100] = 29319, [1200] = 29139,
    [1250] = 36479, [1300] = 43820, [1350] = 51160, [1400] = 58501, [1500] = 63333, [1600] = 65841,
    [1650] = 81402, [1700] = 96963, [1750] = 112524, [1800] = 128085, [1900] = 139818, [2000] = 143646,
    [2050] = 175002, [2100] = 206358, [2150] = 237715, [2200] = 269071, [2300] = 303430, [2400] = 300427,
    [2450] = 365735, [2500] = 431042, [2550] = 496350, [2600] = 561657, [2700] = 637502, [2800] = 626965,
    [2850] = 749398, [2900] = 871832, [2950] = 994265, [3000] = 1116699, [3100] = 1366096, [3200] = 1239132,
    [3250] = 1378142, [3300] = 1515889, [3350] = 1653637, [3400] = 1791384, [3500] = 2198730, [3600] = 1929132,
    [3650] = 2162202, [3700] = 2395272, [3750] = 3065436, [3800] = 3717371, [3900] = 4531187, [4000] = 4369307,
    [4050] = 4973181, [4100] = 5589021, [4150] = 6045811, [4200] = 6495791, [4300] = 7454469, [4400] = 6890977,
    [4450] = 7629191, [4500] = 7980304, [4550] = 8470965, [4600] = 9106907, [4700] = 10740725, [4800] = 9626162,
    [4850] = 10587034, [4900] = 10981732, [4950] = 11747760, [5000] = 12356210, [5100] = 14028735, [5200] = 13192650,
    [5250] = 13663528, [5300] = 14113435, [5350] = 15044541, [5400] = 15760099, [5500] = 17942105, [5600] = 16775952,
    [5650] = 17327942, [5700] = 17872504, [5750] = 19010429, [5800] = 21145602, [5900] = 22690536, [6000] = 22125009,
    [6050] = 23004016, [6100] = 23420504, [6150] = 24233175, [6200] = 25315188, [6300] = 26555439
}

local function GetDefenseRequirementForMonster(monsterName, monsterLvl)
    if monsterLvl and monsterLvl > 0 and MONSTER_LVL_TO_DEF_REQ[monsterLvl] then
        return MONSTER_LVL_TO_DEF_REQ[monsterLvl]
    end
    if monsterName and type(monsterName) == "string" then
        local lvStr = monsterName:match("[Ll][Vv]%.?%s*(%d+)")
        if lvStr then
            local lvl = tonumber(lvStr)
            if lvl and MONSTER_LVL_TO_DEF_REQ[lvl] then
                return MONSTER_LVL_TO_DEF_REQ[lvl]
            end
        end
    end
    if monsterLvl and monsterLvl > 0 then
        if monsterLvl <= 100 then return math.floor(monsterLvl * 1.76)
        elseif monsterLvl <= 200 then return math.floor(176 + (monsterLvl - 100) * 2.14)
        elseif monsterLvl <= 300 then return math.floor(390 + (monsterLvl - 200) * 4.73)
        else return math.floor(monsterLvl * 15)
        end
    end
    return 0
end

-- =========================================================================
-- [MOD FEATURE]: CHỌN BÃI FARM QUÁI TỐT NHẤT DỰA TRÊN PHÒNG THỦ NHÂN VẬT
-- =========================================================================
-- [MOD FEATURE]: DANH SÁCH BÃI QUÁI TARKAN PHÂN CẤP THEO PHÒNG THỦ (EXP X1.0 -> X4.0)
-- Mô tả: Tarkan phân cấp rõ ràng theo 6 bậc quái (Lv150 -> Lv195).
--        Nhân vật luôn được tính toán chọn bãi quái cao nhất mà Thủ nhân vật đáp ứng đủ!
-- =========================================================================
local TARKAN_MONSTER_SPOTS = {
    { x = 166, y = 196, name = "Quái Lv195 (EXP x4.0)", monsterLvl = 195, defenseReq = 390, efficiency = 6 },
    { x = 123, y = 186, name = "Quái Lv195 (EXP x4.0)", monsterLvl = 195, defenseReq = 390, efficiency = 6 },
    { x = 91,  y = 202, name = "Quái Lv195 (EXP x4.0)", monsterLvl = 195, defenseReq = 390, efficiency = 6 },
    { x = 75,  y = 181, name = "Quái Lv195 (EXP x4.0)", monsterLvl = 195, defenseReq = 390, efficiency = 6 },
    { x = 51,  y = 170, name = "Quái Lv195 (EXP x4.0)", monsterLvl = 195, defenseReq = 390, efficiency = 6 },
    { x = 35,  y = 226, name = "Quái Lv195 (EXP x4.0)", monsterLvl = 195, defenseReq = 390, efficiency = 6 },
    { x = 110, y = 138, name = "Quái Lv190 (EXP x3.0)", monsterLvl = 190, defenseReq = 372, efficiency = 5 },
    { x = 88,  y = 138, name = "Quái Lv190 (EXP x3.0)", monsterLvl = 190, defenseReq = 372, efficiency = 5 },
    { x = 68,  y = 121, name = "Quái Lv190 (EXP x3.0)", monsterLvl = 190, defenseReq = 372, efficiency = 5 },
    { x = 59,  y = 149, name = "Quái Lv190 (EXP x3.0)", monsterLvl = 190, defenseReq = 372, efficiency = 5 },
    { x = 37,  y = 148, name = "Quái Lv190 (EXP x3.0)", monsterLvl = 190, defenseReq = 372, efficiency = 5 },
    { x = 105, y = 169, name = "Quái Lv190 (EXP x3.0)", monsterLvl = 190, defenseReq = 372, efficiency = 5 },
    { x = 94,  y = 91,  name = "Quái Lv180 (EXP x2.5)", monsterLvl = 180, defenseReq = 355, efficiency = 4 },
    { x = 65,  y = 70,  name = "Quái Lv180 (EXP x2.5)", monsterLvl = 180, defenseReq = 355, efficiency = 4 },
    { x = 63,  y = 89,  name = "Quái Lv180 (EXP x2.5)", monsterLvl = 180, defenseReq = 355, efficiency = 4 },
    { x = 33,  y = 73,  name = "Quái Lv180 (EXP x2.5)", monsterLvl = 180, defenseReq = 355, efficiency = 4 },
    { x = 37,  y = 96,  name = "Quái Lv180 (EXP x2.5)", monsterLvl = 180, defenseReq = 355, efficiency = 4 },
    { x = 28,  y = 125, name = "Quái Lv180 (EXP x2.5)", monsterLvl = 180, defenseReq = 355, efficiency = 4 },
    { x = 118, y = 100, name = "Quái Lv170 (EXP x2.0)", monsterLvl = 170, defenseReq = 337, efficiency = 3 },
    { x = 105, y = 77,  name = "Quái Lv170 (EXP x2.0)", monsterLvl = 170, defenseReq = 337, efficiency = 3 },
    { x = 104, y = 61,  name = "Quái Lv170 (EXP x2.0)", monsterLvl = 170, defenseReq = 337, efficiency = 3 },
    { x = 87,  y = 46,  name = "Quái Lv170 (EXP x2.0)", monsterLvl = 170, defenseReq = 337, efficiency = 3 },
    { x = 126, y = 24,  name = "Quái Lv170 (EXP x2.0)", monsterLvl = 170, defenseReq = 337, efficiency = 3 },
    { x = 110, y = 43,  name = "Quái Lv170 (EXP x2.0)", monsterLvl = 170, defenseReq = 337, efficiency = 3 },
    { x = 157, y = 81,  name = "Quái Lv160 (EXP x1.5)", monsterLvl = 160, defenseReq = 320, efficiency = 2 },
    { x = 148, y = 62,  name = "Quái Lv160 (EXP x1.5)", monsterLvl = 160, defenseReq = 320, efficiency = 2 },
    { x = 149, y = 43,  name = "Quái Lv160 (EXP x1.5)", monsterLvl = 160, defenseReq = 320, efficiency = 2 },
    { x = 137, y = 93,  name = "Quái Lv160 (EXP x1.5)", monsterLvl = 160, defenseReq = 320, efficiency = 2 },
    { x = 127, y = 74,  name = "Quái Lv160 (EXP x1.5)", monsterLvl = 160, defenseReq = 320, efficiency = 2 },
    { x = 128, y = 57,  name = "Quái Lv160 (EXP x1.5)", monsterLvl = 160, defenseReq = 320, efficiency = 2 },
    { x = 162, y = 102, name = "Quái Lv150 (EXP x1.0)", monsterLvl = 150, defenseReq = 260, efficiency = 1 },
    { x = 182, y = 112, name = "Quái Lv150 (EXP x1.0)", monsterLvl = 150, defenseReq = 260, efficiency = 1 },
    { x = 201, y = 106, name = "Quái Lv150 (EXP x1.0)", monsterLvl = 150, defenseReq = 260, efficiency = 1 },
    { x = 150, y = 119, name = "Quái Lv150 (EXP x1.0)", monsterLvl = 150, defenseReq = 260, efficiency = 1 },
    { x = 164, y = 139, name = "Quái Lv150 (EXP x1.0)", monsterLvl = 150, defenseReq = 260, efficiency = 1 },
    { x = 155, y = 151, name = "Quái Lv150 (EXP x1.0)", monsterLvl = 150, defenseReq = 260, efficiency = 1 },
}

local FALLBACK_MAP_SPOTS = {
    [1003] = { x = 215, y = 45, name = "Devias (Lv 30)", defenseReq = 30 },
    [100201] = { x = 66, y = 236, name = "Dungeon 1 (Bãi Đôi: 66#236)", defenseReq = 80 },
    [100501] = { x = 194, y = 106, name = "Lost Tower 1 (Giữa 2 Bãi Lv 90: 194#106)", defenseReq = 105 },
    [100502] = { x = 171, y = 231, name = "Lost Tower 2 (Bãi Đôi: 171#231)", defenseReq = 180 },
    [100507] = { x = 193, y = 30, name = "Lost Tower 7 (Lv 140)", defenseReq = 277 },
    [1008] = { x = 34, y = 162, name = "Atlantis (Bãi Đôi: 34#162)", defenseReq = 176 },
    [100801] = { x = 34, y = 162, name = "Atlantis (Bãi Đôi: 34#162)", defenseReq = 176 },
    [1009] = { x = 166, y = 196, name = "Tarkan (Quái Lv195)", defenseReq = 390 },
    [100901] = { x = 166, y = 196, name = "Tarkan (Quái Lv195)", defenseReq = 390 },
    [1034] = { x = 85, y = 8, name = "Aida (Lv 200)", defenseReq = 390 },
    [103401] = { x = 85, y = 8, name = "Aida (Lv 200)", defenseReq = 390 },
    [1011] = { x = 15, y = 13, name = "Icarus (Lv 250)", defenseReq = 509 },
    [101101] = { x = 15, y = 13, name = "Icarus (Lv 250)", defenseReq = 509 },
    [1038] = { x = 20, y = 217, name = "Phế Tích Kanturu (Lv 260)", defenseReq = 580 },
    [103801] = { x = 20, y = 217, name = "Phế Tích Kanturu (Lv 260)", defenseReq = 580 },
    [1039] = { x = 71, y = 106, name = "Di Chỉ Kanturu (Lv 290)", defenseReq = 792 },
    [103901] = { x = 71, y = 106, name = "Di Chỉ Kanturu (Lv 290)", defenseReq = 792 },
}

GetBestMonsterFarmPoint = function(curMap)
    local bestPoint = nil
    local targetMap = nil
    pcall(function()
        if not curMap or curMap == 0 then
            curMap = (_G.SceneData and _G.SceneData.mapId) or 0
        end
        if not curMap or curMap == 0 then return end
        curMap = tonumber(curMap)
        targetMap = curMap

        local pointList = nil
        if _G.ClientTable and _G.ClientTable.cfg_Map_minimapManager and _G.ClientTable.cfg_Map_minimapManager.GetMonsterPointList then
            pointList = _G.ClientTable.cfg_Map_minimapManager:GetMonsterPointList(curMap)
        end
        if (not pointList or #pointList == 0) and _G.ClientTable and _G.ClientTable.cfg_Map_minimapManager and _G.ClientTable.cfg_Map_minimapManager.GetDic then
            local allMiniMap = _G.ClientTable.cfg_Map_minimapManager:GetDic()
            if allMiniMap and type(allMiniMap) == "table" then
                pointList = {}
                for _, v in pairs(allMiniMap) do
                    if v and v.mid == curMap and v.position and v.Param then
                        table.insert(pointList, v)
                    end
                end
            end
        end

        local myDef = GetPlayerMonsterDefense()
        local validPoints = {}
        local lowestDefPoint = nil
        local minDefVal = 999999999

        if pointList and type(pointList) == "table" and #pointList > 0 then
            for _, pt in ipairs(pointList) do
                if pt then
                    local coordStr = pt.position or pt.coord or ""
                    local coords = string.split(coordStr, "#")
                    local px = tonumber(coords[1]) or (pt.x and tonumber(pt.x)) or 0
                    local py = tonumber(coords[2]) or (pt.y and tonumber(pt.y)) or 0

                    local mId = pt.Param or pt.monsterId or 0
                    local mName = pt.name or ""
                    local mLvl = 0
                    local mEff = 0

                    -- 1. Trích xuất cấp độ quái từ tên bãi (ví dụ "Quái Lv110" -> 110)
                    local lvStr = mName:match("[Ll][Vv]%.?%s*(%d+)")
                    if lvStr then
                        mLvl = tonumber(lvStr) or 0
                    end

                    -- 2. Trích xuất mức độ hiệu suất (sao) từ point icon (ví dụ "ico_efficiency_6" -> 6)
                    local ptStr = tostring(pt.point or "")
                    local effStr = ptStr:match("(%d+)")
                    if effStr then
                        mEff = tonumber(effStr) or 0
                    end

                    -- 3. Lấy tên quái từ cfg_Monster_monsterManager nếu có
                    if mId > 0 and _G.ClientTable and _G.ClientTable.cfg_Monster_monsterManager then
                        local mCfg = _G.ClientTable.cfg_Monster_monsterManager:TryGetValue(mId)
                        if mCfg then
                            if mLvl <= 0 and mCfg.level and tonumber(mCfg.level) > 0 then
                                mLvl = tonumber(mCfg.level)
                            end
                            if not mName or mName:find("Quái") or #mName == 0 then
                                if mCfg.name and #mCfg.name > 0 then
                                    mName = string.format("%s (Lv %d)", mCfg.name, mLvl)
                                end
                            end
                        end
                    end

                    -- 4. Tính Thủ đề cử chuẩn xác (từ bảng cfg_OnHook_Point_List chuẩn)
                    local defReq = GetDefenseRequirementForMonster(mName, mLvl)

                    if px > 0 and py > 0 and (mLvl > 0 or defReq > 0 or mEff > 0) then
                        local ptEntry = {
                            id = pt.id or 0,
                            name = mName,
                            x = px,
                            y = py,
                            defenseReq = defReq,
                            monsterLvl = mLvl,
                            efficiency = mEff,
                            monsterId = mId,
                            mapId = curMap
                        }

                        if defReq > 0 and defReq < minDefVal then
                            minDefVal = defReq
                            lowestDefPoint = ptEntry
                        end

                        -- Kiểm tra phòng thủ nhân vật đủ đáp ứng thủ yêu cầu của bãi
                        if myDef >= defReq and defReq > 0 then
                            table.insert(validPoints, ptEntry)
                        end
                    end
                end
            end
        end

        -- Nếu map mục tiêu là Tarkan, bổ sung danh sách bãi phân cấp chuẩn của Tarkan
        if (curMap == 1009 or curMap == 100901) then
            for _, spot in ipairs(TARKAN_MONSTER_SPOTS) do
                if myDef >= spot.defenseReq then
                    table.insert(validPoints, {
                        id = curMap,
                        name = "Tarkan " .. spot.name,
                        x = spot.x,
                        y = spot.y,
                        defenseReq = spot.defenseReq,
                        monsterLvl = spot.monsterLvl,
                        efficiency = spot.efficiency or 1,
                        monsterId = 0,
                        mapId = curMap
                    })
                end
            end
        end

        -- SẮP XẾP BÃI QUÁI THEO THỨ TỰ ƯU TIÊN:
        -- 1. Cấp độ quái cao nhất (monsterLvl DESC) mà myDef >= defReq
        -- 2. Hiệu suất mật độ quái cao nhất (efficiency DESC)
        -- 3. Phòng thủ yêu cầu cao nhất (defenseReq DESC)
        if #validPoints > 0 then
            table.sort(validPoints, function(a, b)
                if a.monsterLvl ~= b.monsterLvl then
                    return a.monsterLvl > b.monsterLvl
                end
                if a.efficiency ~= b.efficiency then
                    return a.efficiency > b.efficiency
                end
                return a.defenseReq > b.defenseReq
            end)
            bestPoint = validPoints[1]
            targetMap = curMap
        else
            -- =========================================================================
            -- [MOD FEATURE]: TỰ ĐỘNG DÒ TÌM & LÙI MAP KHI QUÁI MAP HIỆN TẠI QUÁ SỨC
            -- Mô tả: Nếu trong map hiện tại không có bãi nào đáp ứng (Thủ nhân vật < Thủ yêu cầu),
            --        bot tự động quét danh sách map từ cao xuống thấp để lùi về map phù hợp với thủ!
            -- =========================================================================
            local MAP_STEP_DOWN_LIST = {
                { mapId = 1009, name = "Tarkan", minDef = 260, minLvl = 150 },
                { mapId = 100507, name = "Lost Tower 7", minDef = 277, minLvl = 80 },
                { mapId = 1008, name = "Atlantis", minDef = 176, minLvl = 100 },
                { mapId = 100502, name = "Lost Tower 2", minDef = 180, minLvl = 80 },
                { mapId = 100501, name = "Lost Tower 1", minDef = 105, minLvl = 60 },
                { mapId = 100201, name = "Dungeon 1", minDef = 80, minLvl = 40 },
                { mapId = 1003, name = "Devias", minDef = 30, minLvl = 20 },
            }

            for _, cand in ipairs(MAP_STEP_DOWN_LIST) do
                if cand.mapId ~= curMap and myDef >= cand.minDef then
                    local candPts = nil
                    if _G.ClientTable and _G.ClientTable.cfg_Map_minimapManager and _G.ClientTable.cfg_Map_minimapManager.GetMonsterPointList then
                        candPts = _G.ClientTable.cfg_Map_minimapManager:GetMonsterPointList(cand.mapId)
                    end
                    if (not candPts or #candPts == 0) and _G.ClientTable and _G.ClientTable.cfg_Map_minimapManager and _G.ClientTable.cfg_Map_minimapManager.GetDic then
                        local allMiniMap = _G.ClientTable.cfg_Map_minimapManager:GetDic()
                        if allMiniMap and type(allMiniMap) == "table" then
                            candPts = {}
                            for _, v in pairs(allMiniMap) do
                                if v and v.mid == cand.mapId and v.position and v.Param then
                                    table.insert(candPts, v)
                                end
                            end
                        end
                    end

                    local candValid = {}
                    if candPts and type(candPts) == "table" and #candPts > 0 then
                        for _, pt in ipairs(candPts) do
                            local coordStr = pt.position or pt.coord or ""
                            local coords = string.split(coordStr, "#")
                            local px = tonumber(coords[1]) or (pt.x and tonumber(pt.x)) or 0
                            local py = tonumber(coords[2]) or (pt.y and tonumber(pt.y)) or 0
                            local mName = pt.name or ""
                            local mLvl = 0
                            local lvStr = mName:match("[Ll][Vv]%.?%s*(%d+)")
                            if lvStr then mLvl = tonumber(lvStr) or 0 end
                            local defReq = GetDefenseRequirementForMonster(mName, mLvl)
                            if px > 0 and py > 0 and myDef >= defReq and defReq > 0 then
                                table.insert(candValid, {
                                    id = pt.id or 0,
                                    name = mName,
                                    x = px,
                                    y = py,
                                    defenseReq = defReq,
                                    monsterLvl = mLvl,
                                    efficiency = 1,
                                    monsterId = pt.Param or 0,
                                    mapId = cand.mapId
                                })
                            end
                        end
                    end

                    if cand.mapId == 1009 then
                        for _, spot in ipairs(TARKAN_MONSTER_SPOTS) do
                            if myDef >= spot.defenseReq then
                                table.insert(candValid, {
                                    id = cand.mapId,
                                    name = "Tarkan " .. spot.name,
                                    x = spot.x,
                                    y = spot.y,
                                    defenseReq = spot.defenseReq,
                                    monsterLvl = spot.monsterLvl,
                                    efficiency = spot.efficiency or 1,
                                    monsterId = 0,
                                    mapId = cand.mapId
                                })
                            end
                        end
                    end

                    if #candValid > 0 then
                        table.sort(candValid, function(a, b)
                            if a.monsterLvl ~= b.monsterLvl then return a.monsterLvl > b.monsterLvl end
                            return a.defenseReq > b.defenseReq
                        end)
                        bestPoint = candValid[1]
                        targetMap = cand.mapId
                        break
                    elseif FALLBACK_MAP_SPOTS[cand.mapId] and myDef >= FALLBACK_MAP_SPOTS[cand.mapId].defenseReq then
                        local fb = FALLBACK_MAP_SPOTS[cand.mapId]
                        bestPoint = {
                            id = cand.mapId,
                            name = fb.name,
                            x = fb.x,
                            y = fb.y,
                            defenseReq = fb.defenseReq,
                            monsterLvl = 100,
                            efficiency = 1,
                            monsterId = 0,
                            mapId = cand.mapId
                        }
                        targetMap = cand.mapId
                        break
                    end
                end
            end

            -- Nếu vẫn chưa tìm được: fallback về điểm nhỏ nhất của map hiện tại
            if not bestPoint then
                if lowestDefPoint then
                    bestPoint = lowestDefPoint
                    targetMap = curMap
                elseif FALLBACK_MAP_SPOTS[curMap] then
                    local fb = FALLBACK_MAP_SPOTS[curMap]
                    bestPoint = {
                        id = curMap,
                        name = fb.name,
                        x = fb.x,
                        y = fb.y,
                        defenseReq = fb.defenseReq,
                        monsterLvl = 100,
                        efficiency = 1,
                        monsterId = 0,
                        mapId = curMap
                    }
                    targetMap = curMap
                end
            end
        end

        -- =========================================================================
        -- [MOD FEATURE]: CỐ ĐỊNH TỌA ĐỘ VÀNG TẠI CÁC BÃI ĐÔI TỐI ƯU EXP
        -- Mô tả: Cố định vị trí đứng giữa các bãi quái để tối đa gấp đôi hiệu suất train farm,
        --        không dịch chuyển đến tọa độ góc của riêng 1 bãi.
        --        - Dungeon 1 (100201): 66#236
        --        - Lost Tower 1 (100501): 194#106
        --        - Lost Tower 2 (100502): 171#231
        --        - Atlantis (1008 / 100801): 34#162
        -- =========================================================================
        if bestPoint then
            local m = targetMap or curMap
            if m == 100201 or curMap == 100201 or targetMap == 100201 then
                bestPoint.x = 66
                bestPoint.y = 236
                bestPoint.name = "Dungeon 1 (Bãi Đôi: 66#236)"
            elseif m == 100501 or curMap == 100501 or targetMap == 100501 then
                bestPoint.x = 194
                bestPoint.y = 106
                bestPoint.name = "Lost Tower 1 (Giữa 2 Bãi Lv 90: 194#106)"
            elseif m == 100502 or curMap == 100502 or targetMap == 100502 then
                bestPoint.x = 171
                bestPoint.y = 231
                bestPoint.name = "Lost Tower 2 (Bãi Đôi: 171#231)"
            elseif m == 1008 or m == 100801 or curMap == 1008 or targetMap == 1008 or curMap == 100801 or targetMap == 100801 then
                bestPoint.x = 34
                bestPoint.y = 162
                bestPoint.name = "Atlantis (Bãi Đôi: 34#162)"
            end
        end
    end)
    return bestPoint, (targetMap or curMap)
end
_G.GetBestMonsterFarmPoint = GetBestMonsterFarmPoint

-- =========================================================================
-- [MOD FEATURE]: NGẮT TÌM ĐƯỜNG & DI CHUYỂN NHẸ TẠI CHỖ (BREAK PATHFINDER JIGGLE)
-- Mô tả: Dừng di chuyển, xóa dữ liệu PathFinder và nhích nhẹ +-1 ô để chống lag/chạy ngược về điểm hồi sinh đầu map.
--        Kế thừa kỹ thuật Jiggle chuẩn từ hệ thống săn Boss của bản Client.
-- =========================================================================
local function Mod_PerformStopMoveJiggle(targetX, targetY)
    pcall(function()
        if _G.PathFinderManager and _G.PathFinderManager.ResetData then
            _G.PathFinderManager.ResetData()
        end
        local me = _G.RoleManager and _G.RoleManager.me
        if me then
            if me.StopMove then me:StopMove() end
            if me.SetAutoTaskFight then me:SetAutoTaskFight("None") end
            if me.MoveTo then
                local meX = targetX or (me.serverCoord and me.serverCoord.x) or (me.data and me.data.x) or (me.cellPos and me.cellPos.x) or 0
                local meY = targetY or (me.serverCoord and me.serverCoord.y) or (me.data and me.data.y) or (me.cellPos and me.cellPos.y) or 0
                if meX > 0 and meY > 0 then
                    local dx = math.random(-1, 1)
                    local dy = math.random(-1, 1)
                    if dx == 0 and dy == 0 then dx = 1; dy = 1 end
                    me:MoveTo({ x = meX + dx, y = meY + dy })
                end
            end
        end
    end)
end
_G.Mod_PerformStopMoveJiggle = Mod_PerformStopMoveJiggle

-- =========================================================================
-- [MOD FEATURE]: BAY SIÊU TỐC VỀ BÃI TRAIN / BÃI QUÁI BẰNG REQCALLFLAG (0ms INSTANT TELEPORT)
-- Mô tả: Sử dụng ReqCallFlag để dịch chuyển tức thì (0ms) về đúng tọa độ bãi train / bãi farm
--        tối ưu theo Phòng thủ thực tế của nhân vật, không dùng chạy bộ chậm chạp.
--        Nếu bãi tối ưu nằm ở map khác (lùi map), tự động dùng ReqTransmit chuyển map!
-- =========================================================================
TeleportToBestFarmPoint = function(forcedMap)
    local curMap = (_G.SceneData and _G.SceneData.mapId) or 0
    curMap = tonumber(curMap) or 0
    local checkMap = forcedMap or curMap
    local bestPt, targetMap = GetBestMonsterFarmPoint(checkMap)
    targetMap = forcedMap or targetMap or curMap

    if not bestPt or not bestPt.x or not bestPt.y or bestPt.x == 0 or bestPt.y == 0 then 
        return false 
    end

    -- 1. Nếu bãi tối ưu nằm ở Map khác -> Dùng ReqCallFlag + ReqTransmit chuyển sang Map mục tiêu
    if targetMap ~= curMap and targetMap > 0 then
        Log(string.format("-> [CHUYỂN MAP FARM 0ms]: Thủ hiện tại (%d) -> Dùng ReqCallFlag bay thẳng tới Map %d (%s: %d#%d)!", 
            GetPlayerMonsterDefense(), targetMap, tostring(bestPt.name), bestPt.x, bestPt.y), true)
        SaveOutput()
        local lineId = (_G.SceneData and _G.SceneData.line) or 1
        pcall(function()
            if _G.networkRequest and _G.networkRequest.ReqCallFlag then
                _G.networkRequest.ReqCallFlag(1, 0, targetMap, lineId, bestPt.x, bestPt.y, 0)
            end
            if _G.NetManager and _G.MapMessage and _G.MapMessage.ReqCallFlag then
                _G.NetManager.Send(_G.MapMessage.ReqCallFlag, {
                    type = 1,
                    rid = 0,
                    mapId = targetMap,
                    line = lineId,
                    x = bestPt.x,
                    y = bestPt.y,
                    hostId = 0
                })
            end
            if _G.networkRequest and _G.networkRequest.ReqTransmit then
                _G.networkRequest.ReqTransmit(targetMap, lineId, bestPt.x, bestPt.y)
            end
        end)
        return true
    end

    -- 2. Kiểm tra cự ly hiện tại tới bãi farm trong cùng Map
    local pMe = _G.RoleManager and _G.RoleManager.me
    local myPos = (pMe and pMe.cellPos) or (pMe and pMe.serverCoord)
    if myPos and myPos.x and myPos.y then
        local myX = tonumber(myPos.x) or 0
        local myY = tonumber(myPos.y) or 0
        local dist = math.sqrt((myX - bestPt.x)^2 + (myY - bestPt.y)^2)
        if dist <= 5 then
            -- Đã ở ngay sát bãi farm (<= 5 ô), kích hoạt AutoFight xả skill
            pcall(function()
                if pMe.StopMove then pMe:StopMove() end
                if pMe.SetAutoFight then pMe:SetAutoFight(_G.AutoFightStrKey and _G.AutoFightStrKey.AutoFight or "AutoFight") end
                if pMe.SetAutoHookFight then pMe:SetAutoHookFight(true) end
                if pMe.meAutoFight and pMe.meAutoFight.SetAutoFightHookStart then pMe.meAutoFight:SetAutoFightHookStart(true) end
                if _G.QiJiHelperData and _G.QiJiHelperData.SetAutoFightData then _G.QiJiHelperData.SetAutoFightData(true) end
            end)
            return false
        end
    end

    Log(string.format("-> [BAY BÃI FARM 0ms]: ReqCallFlag bay thẳng tới bãi quái: %s (Tọa độ: %d#%d | Thủ yêu cầu: %d)...", 
        tostring(bestPt.name), bestPt.x, bestPt.y, bestPt.defenseReq or 0), true)
    
    pcall(function()
        local lineId = (_G.SceneData and _G.SceneData.line) or 1

        -- 1. Gửi lệnh ReqCallFlag bay thẳng siêu tốc 0ms tới tọa độ (bestPt.x, bestPt.y)
        if _G.networkRequest and _G.networkRequest.ReqCallFlag then
            _G.networkRequest.ReqCallFlag(1, 0, curMap, lineId, bestPt.x, bestPt.y, 0)
        end
        if _G.NetManager and _G.MapMessage and _G.MapMessage.ReqCallFlag then
            _G.NetManager.Send(_G.MapMessage.ReqCallFlag, {
                type = 1,
                rid = 0,
                mapId = curMap,
                line = lineId,
                x = bestPt.x,
                y = bestPt.y,
                hostId = 0
            })
        end
        if _G.networkRequest and _G.networkRequest.ReqTransmit then
            _G.networkRequest.ReqTransmit(curMap, lineId, bestPt.x, bestPt.y)
        end

        -- Tắt AutoTask của game gốc ngay lập tức để không dắt bộ ngược về đầu map
        pcall(function()
            if _G.AutoTaskManage then
                if _G.AutoTaskManage.SetAutoTask then _G.AutoTaskManage.SetAutoTask(false) end
                if _G.AutoTaskManage.SetCurAutoTaskState then _G.AutoTaskManage.SetCurAutoTaskState(false) end
                if _G.AutoTaskManage.RemoveAutoTask then _G.AutoTaskManage.RemoveAutoTask(true) end
            end
            if _G.TaskManager and _G.TaskManager.TaskPathStop then
                _G.TaskManager.TaskPathStop()
            end
        end)

        -- 2. Bước di chuyển nhẹ (Jiggle +-1 ô) sau khi bay 0.35s để đồng bộ tọa độ server và triệt tiêu lệnh chạy ngược
        Timer.Start(0.35, function()
            pcall(function()
                if Mod_PerformStopMoveJiggle then
                    Mod_PerformStopMoveJiggle(bestPt.x, bestPt.y)
                end
            end)

            -- 3. Sau khi nhích nhẹ xong: Dừng di chuyển, chốt vị trí căn cứ tại bãi farm mới và bật AutoFight
            Timer.Start(0.35, function()
                pcall(function()
                    local me = _G.RoleManager and _G.RoleManager.me
                    if me then
                        if me.StopMove then me:StopMove() end
                        if me.SetAutoFight then me:SetAutoFight(_G.AutoFightStrKey and _G.AutoFightStrKey.AutoFight or "AutoFight") end
                        if me.SetAutoHookFight then me:SetAutoHookFight(true) end
                        if me.meAutoFight and me.meAutoFight.SetAutoFightHookStart then me.meAutoFight:SetAutoFightHookStart(true) end
                    end
                    if _G.QiJiHelperData then
                        if CS.UnityEngine and CS.UnityEngine.Vector2Int then
                            _G.QiJiHelperData.meCellPos = CS.UnityEngine.Vector2Int(bestPt.x, bestPt.y)
                        end
                        if _G.QiJiHelperData.SettingData and _G.QiJiHelperData.SettingData.ReturnHome then
                            _G.QiJiHelperData.SettingData.ReturnHome.IsReturn = false
                        end
                        _G.QiJiHelperData.nextReturnHomeTime = 999999999
                        if _G.QiJiHelperData.SetAutoFightData then
                            _G.QiJiHelperData.SetAutoFightData(true)
                        end
                    end
                    if _G.QiJiHelperController and _G.QiJiHelperController.SetReturnHome then
                        _G.QiJiHelperController.SetReturnHome(false)
                    end
                end)
            end)
        end)
    end)
    return true
end
_G.TeleportToBestFarmPoint = TeleportToBestFarmPoint

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG CƯỜNG HÓA ĐỀU TRANG BỊ ĐANG MẶC (+5 -> +10 -> +15)
-- Mô tả: Tự động quét toàn bộ trang bị đang mặc trên người (Mũ, Áo, Quần, Găng, Giày, Vũ khí...)
--        Cường hóa đều theo từng bậc:
--        - Bậc 1: Tất cả lên +5
--        - Bậc 2: Tất cả lên +10
--        - Bậc 3: Tất cả lên +15 (hoặc tối đa cho tới khi hết Đá Chúc Phúc / Đá Linh Hồn / Vàng)
-- =========================================================================
_G.AutoEvenEnhanceRunning = false
_G.Bot_HasDoneEnhanceAfterSnowBug = _G.Bot_HasDoneEnhanceAfterSnowBug or false

local function GetEquippedItemsForEnhance()
    local equips = {}
    local equipsData = nil
    pcall(function()
        if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.data and _G.RoleManager.me.data.equipsData then
            equipsData = _G.RoleManager.me.data.equipsData.Data
        end
        if not equipsData and _G.ViewData and _G.ViewData.meData and _G.ViewData.meData.equipsData then
            equipsData = _G.ViewData.meData.equipsData.Data
        end
    end)
    if not equipsData then return equips end

    for slot, eq in pairs(equipsData) do
        if eq and eq.id and (eq.tblEquip or eq.tblItem) then
            local intensifyCfg = nil
            pcall(function()
                if _G.MeEquipController and _G.MeEquipController.GetEquipIntensifyCfgByEquipData then
                    intensifyCfg = _G.MeEquipController.GetEquipIntensifyCfgByEquipData(eq)
                end
            end)
            if intensifyCfg then
                local itemName = (eq.tblItem and eq.tblItem.name) or ("Slot_" .. tostring(slot))
                local curLvl = eq.intensify or 0
                table.insert(equips, {
                    slot = slot,
                    item = eq,
                    id = eq.id,
                    name = itemName,
                    intensify = curLvl,
                    cfg = intensifyCfg
                })
            end
        end
    end

    -- Sắp xếp theo slot để thứ tự nâng đồ ổn định
    table.sort(equips, function(a, b) return a.slot < b.slot end)
    return equips
end
_G.GetEquippedItemsForEnhance = GetEquippedItemsForEnhance

local function CanEnhanceItem(eqItem)
    if not eqItem or not eqItem.id then return false, "Không có item hợp lệ" end
    local cfg = nil
    pcall(function()
        if _G.MeEquipController and _G.MeEquipController.GetEquipIntensifyCfgByEquipData then
            cfg = _G.MeEquipController.GetEquipIntensifyCfgByEquipData(eqItem)
        end
    end)
    if not cfg then return false, "Không tìm thấy cấu hình cường hóa" end
    if not cfg.cost or #cfg.cost == 0 then return false, "Không có chi phí cường hóa" end

    local parts = string.split(cfg.cost, "&")
    for _, p in ipairs(parts) do
        local sub = string.split(p, "#")
        if #sub >= 2 then
            local matId = tonumber(sub[1])
            local needCount = tonumber(sub[2])
            local haveCount = 0
            pcall(function()
                if matId == 1000021 or matId == 1001 then
                    -- Vàng khoá / vàng
                    haveCount = (_G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId and _G.BagInfoData.GetItemTotalCountByItemId(matId)) or 0
                    if haveCount < needCount and _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.data and _G.RoleManager.me.data.gold then
                        haveCount = _G.RoleManager.me.data.gold
                    end
                else
                    haveCount = (_G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId and _G.BagInfoData.GetItemTotalCountByItemId(matId)) or 0
                end
            end)
            if haveCount < needCount then
                local matName = "Nguyên liệu " .. tostring(matId)
                if matId == 6000091 then matName = "Đá Chúc Phúc"
                elseif matId == 6000101 then matName = "Đá Linh Hồn"
                elseif matId == 1000021 or matId == 1001 then matName = "Vàng Khoá"
                elseif _G.ClientTable and _G.ClientTable.cfg_Item_itemManager then
                    pcall(function()
                        local iTbl = _G.ClientTable.cfg_Item_itemManager:TryGetValue(matId)
                        if iTbl and iTbl.name then matName = iTbl.name end
                    end)
                end
                return false, string.format("Thiếu %s (Cần: %d | Có trong túi: %d)", matName, needCount, haveCount)
            end
        end
    end
    return true, "Đủ nguyên liệu"
end
_G.CanEnhanceItem = CanEnhanceItem

AutoEvenEnhanceEquipments = function(maxTargetLvl, onFinished) if _G.Mod_TimerEnhanceEquipments then return _G.Mod_TimerEnhanceEquipments(maxTargetLvl, onFinished) end
    if _G.AutoEvenEnhanceRunning then
        _G.Log("-> [CƯỜNG HÓA] Đang có tiến trình cường hóa đang chạy, vui lòng đợi!", true)
        return
    end
    _G.AutoEvenEnhanceRunning = true
    maxTargetLvl = maxTargetLvl or 30

    -- Tự động mặc đồ tốt nhất trước khi cường hóa
    pcall(function()
        if _G.RoleEquipUtility and _G.RoleEquipUtility.AutoWearAll then
            _G.RoleEquipUtility.AutoWearAll()
        end
    end)

    local targetTiers = { 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 30 }
    local activeTiers = {}
    for _, t in ipairs(targetTiers) do
        if t <= maxTargetLvl then
            table.insert(activeTiers, t)
        end
    end
    if #activeTiers == 0 or activeTiers[#activeTiers] < maxTargetLvl then
        table.insert(activeTiers, maxTargetLvl)
    end

    local function DoEnhanceRoutine()
        _G.Log(string.format(">>> [CƯỜNG HÓA ĐỀU] Bắt đầu nâng cấp trang bị (Mục tiêu: +%d) <<<", maxTargetLvl), false)

        if Coroutine and Coroutine.Wait then Coroutine.Wait(0.5) end

        local blessCount = (_G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId and _G.BagInfoData.GetItemTotalCountByItemId(6000091)) or 0
        local soulCount = (_G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId and _G.BagInfoData.GetItemTotalCountByItemId(6000101)) or 0
        _G.Log(string.format("-> [KHO NGUYÊN LIỆU] Đá Chúc Phúc: %d viên | Đá Linh Hồn: %d viên", blessCount, soulCount), false)

        local totalEnhancedCount = 0
        local cannotEnhanceAnyMore = false

        for _, currentTier in ipairs(activeTiers) do
            if cannotEnhanceAnyMore or _G.Bot_PauseTask or not _G.Bot_Running then break end

            local tierDone = false
            local loopCount = 0
            local maxTierLoops = 300
            local enhancedInTier = 0
            local skippedIds = {}

            while not tierDone and loopCount < maxTierLoops do
                if _G.Bot_PauseTask or not _G.Bot_Running then break end
                loopCount = loopCount + 1

                -- 1. Quét danh sách trang bị đang mặc
                local equips = GetEquippedItemsForEnhance()
                if not equips or #equips == 0 then
                    tierDone = true
                    break
                end

                -- 2. Tìm trang bị có cấp nhỏ nhất (< currentTier) chưa bị bỏ qua
                local candidate = nil
                local minLvl = 999
                for _, eq in ipairs(equips) do
                    local curLvl = eq.item.intensify or 0
                    if curLvl < currentTier and curLvl < minLvl and not skippedIds[eq.id] then
                        minLvl = curLvl
                        candidate = eq
                    end
                end

                -- Nếu không còn candidate nào trong tier này:
                if not candidate then
                    local anyUnderTier = false
                    for _, eq in ipairs(equips) do
                        if (eq.item.intensify or 0) < currentTier then
                            anyUnderTier = true
                            break
                        end
                    end
                    if anyUnderTier then
                        -- Còn món dưới tier nhưng tất cả đều thiếu nguyên liệu -> Hết nguyên liệu nâng tier này và cao hơn
                        cannotEnhanceAnyMore = true
                        _G.Log(string.format("-> [HẾT NGUYÊN LIỆU]: Đã nâng tối đa có thể với số Đá/Vàng hiện có trong túi!"), false)
                    else
                        if enhancedInTier > 0 then
                            _G.Log(string.format(">>> [TIER +%d HOÀN THÀNH]: Tất cả trang bị đã đạt +%d! <<<", currentTier, currentTier), true)
                            SaveOutput()
                        end
                    end
                    tierDone = true
                    break
                end

                -- 3. Kiểm tra nguyên liệu của candidate
                local canDo, reason = CanEnhanceItem(candidate.item)
                if not canDo then
                    -- Bỏ qua món này trong lượt nâng hiện tại, tiếp tục thử các món khác
                    skippedIds[candidate.id] = true
                else
                    -- 4. Gửi lệnh Cường hóa món đồ candidate
                    local curLvl = candidate.item.intensify or 0
                    local curBless = (_G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId and _G.BagInfoData.GetItemTotalCountByItemId(6000091)) or 0
                    totalEnhancedCount = totalEnhancedCount + 1
                    enhancedInTier = enhancedInTier + 1
                    _G.Log(string.format("-> [ĐẬP ĐỒ]: %s (Slot %d | Cấp: +%d -> +%d | Đá Chúc Phúc còn: %d)...", 
                        candidate.name, candidate.slot, curLvl, curLvl + 1, curBless), false)

                    pcall(function()
                        if _G.MeEquipController and _G.MeEquipController.ReqEquipIntensify then
                            _G.MeEquipController.ReqEquipIntensify(candidate.id)
                        elseif _G.networkRequest and _G.networkRequest.ReqEquipIntensify then
                            _G.networkRequest.ReqEquipIntensify(candidate.id)
                        elseif _G.NetManager and _G.EquipMessage and _G.EquipMessage.ReqEquipIntensify then
                            _G.NetManager.Send(_G.EquipMessage.ReqEquipIntensify, { equipId = candidate.id })
                        end
                    end)

                    -- Chờ server phản hồi và cập nhật equipsData
                    if Coroutine and Coroutine.Wait then
                        Coroutine.Wait(0.2)
                    end
                end
            end

            if Coroutine and Coroutine.Wait then
                Coroutine.Wait(0.5)
            end
        end

        if totalEnhancedCount > 0 then
            _G.Log(string.format(">>> [CƯỜNG HÓA]: Đã xử lý nâng cấp %d lần (Mục tiêu: +%d) <<<", totalEnhancedCount, maxTargetLvl), true)
        else
            _G.Log(">>> [CƯỜNG HÓA]: Đã xử lý <<<", false)
        end
        SaveOutput()

        _G.AutoEvenEnhanceRunning = false
        _G.Bot_HasDoneEnhanceAfterSnowBug = true
        if onFinished then pcall(onFinished) end
    end

    if Coroutine and Coroutine.Start then
        Coroutine.Start(DoEnhanceRoutine)
    else
        -- Fallback dùng Timer nếu môi trường không hỗ trợ Coroutine
        local curTierIdx = 1
        local totalEnhancedCount = 0
        local enhanceTimer = nil
        local skippedIds = {}
        enhanceTimer = Timer.StartLoop(0.25, -1, function()
            if _G.Bot_PauseTask or not _G.Bot_Running or curTierIdx > #activeTiers then
                if enhanceTimer then Timer.Stop(enhanceTimer) end
                _G.AutoEvenEnhanceRunning = false
                _G.Bot_HasDoneEnhanceAfterSnowBug = true
                if totalEnhancedCount > 0 then
                    _G.Log(string.format(">>> [CƯỜNG HÓA]: Đã xử lý nâng cấp %d lần <<<", totalEnhancedCount), true)
                else
                    _G.Log(">>> [CƯỜNG HÓA]: Đã xử lý <<<", false)
                end
                SaveOutput()
                if onFinished then pcall(onFinished) end
                return
            end

            local currentTier = activeTiers[curTierIdx]
            local equips = GetEquippedItemsForEnhance()
            local candidate = nil
            local minLvl = 999
            for _, eq in ipairs(equips) do
                local curLvl = eq.item.intensify or 0
                if curLvl < currentTier and curLvl < minLvl and not skippedIds[eq.id] then
                    minLvl = curLvl
                    candidate = eq
                end
            end

            if not candidate then
                local anyUnderTier = false
                for _, eq in ipairs(equips) do
                    if (eq.item.intensify or 0) < currentTier then
                        anyUnderTier = true
                        break
                    end
                end
                if anyUnderTier then
                    -- Hết nguyên liệu nâng tier này
                    if enhanceTimer then Timer.Stop(enhanceTimer) end
                    _G.AutoEvenEnhanceRunning = false
                    _G.Bot_HasDoneEnhanceAfterSnowBug = true
                    if totalEnhancedCount > 0 then
                        _G.Log(string.format(">>> [CƯỜNG HÓA]: Đã xử lý nâng cấp %d lần <<<", totalEnhancedCount), true)
                    end
                    SaveOutput()
                    if onFinished then pcall(onFinished) end
                    return
                else
                    skippedIds = {}
                    curTierIdx = curTierIdx + 1
                    return
                end
            end

            local canDo, reason = CanEnhanceItem(candidate.item)
            if not canDo then
                skippedIds[candidate.id] = true
                return
            end

            totalEnhancedCount = totalEnhancedCount + 1
            local curLvl = candidate.item.intensify or 0
            pcall(function()
                if _G.MeEquipController and _G.MeEquipController.ReqEquipIntensify then
                    _G.MeEquipController.ReqEquipIntensify(candidate.id)
                end
            end)
            _G.Log(string.format("-> [ĐẬP ĐỒ]: %s (+%d -> +%d)", candidate.name, curLvl, curLvl + 1), false)
        end)
    end
end
_G.AutoEvenEnhanceEquipments = AutoEvenEnhanceEquipments

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG MẶC TRANG BỊ MẠNH HƠN TỪ TÚI ĐỒ (AUTO EQUIP BETTER GEAR)
-- =========================================================================
AutoEquipBetterItems = function() if _G.Mod_AutoEquipBetterItems then return _G.Mod_AutoEquipBetterItems() end
    pcall(function()
        if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.id then
            _G.PlayerPrefs.SetString(tostring(_G.RoleManager.me.id), "noFirst")
            _G.PlayerPrefs.Save()
        end

        -- =========================================================================
        -- [MOD]: ƯU TIÊN PHÂN BỔ ĐIỂM TIỀM NĂNG
        -- Phân bổ điểm tiềm năng trước
        -- =========================================================================
        if AutoAddAttributePoints then
            pcall(AutoAddAttributePoints)
        end
        
        -- 1. Bấm Trang bị ngay nếu popup đang mở
        local tipUI = _G.UIManager and _G.UIID and _G.UIID.Equip_TIpsUI and _G.UIManager.GetUiByName(_G.UIID.Equip_TIpsUI)
        if tipUI and (tipUI.btn_quickequip and not IsObjectNil(tipUI.btn_quickequip)) then
            if tipUI.Btn_quickequip then tipUI:Btn_quickequip() end
        end
        
        -- 2. Quét túi đồ tìm trang bị tăng lực chiến hoặc có Bậc/Phẩm chất cao hơn
        if _G.BagInfoData and _G.BagInfoData.GetTotalBag and _G.RoleEquipUtility then
            local bag = _G.BagInfoData.GetTotalBag()
            if bag then
                local equipsData = _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.data and _G.RoleManager.me.data.equipsData and _G.RoleManager.me.data.equipsData.Data
                for _, item in pairs(bag) do
                    if item and item.id and item.tblEquip then
                        local iName = tostring(item.tblItem and item.tblItem.name or item.name or item.id)
                        local canPos = nil
                        if _G.RoleEquipUtility.WearEquipIndex then
                            canPos = _G.RoleEquipUtility.WearEquipIndex(item)
                        end
                        local oldEquip = equipsData and canPos and equipsData[canPos]

                        local canWear = false

                        -- =========================================================================
                        -- [MOD FEATURE]: KIỂM TRA ĐỦ ĐIỂM THUỘC TÍNH TRƯỚC KHI MẶC / CHUYỂN CƯỜNG HÓA
                        -- Mô tả: Chỉ cho phép mặc nếu nhân vật thực sự đủ điểm (CheckUseItem == true).
                        --        Nếu thiếu điểm (Sức mạnh, Thân pháp, Năng lượng...) -> Tuyệt đối bỏ qua!
                        -- =========================================================================
                        local isPointEnoughToWear = false
                        if _G.RoleEquipUtility and _G.RoleEquipUtility.CheckUseItem then
                            local ok, _ = _G.RoleEquipUtility.CheckUseItem(item, (_G.CheckUseItemWay and _G.CheckUseItemWay.NotAddPoint) or 1)
                            if ok == true then
                                isPointEnoughToWear = true
                            end
                        else
                            isPointEnoughToWear = true
                        end

                        -- Kiểm tra trực tiếp các chỉ số yêu cầu của item để đảm bảo an toàn tuyệt đối
                        if isPointEnoughToWear then
                            local tItem = item.tblItem or (item.GetTblItem and item:GetTblItem())
                            if tItem and _G.ViewData and _G.ViewData.meData and _G.EAttributeType then
                                local myStr = _G.ViewData.meData:GetAttribute(_G.EAttributeType.strength) or 0
                                local myAgi = _G.ViewData.meData:GetAttribute(_G.EAttributeType.agility) or 0
                                local myEne = _G.ViewData.meData:GetAttribute(_G.EAttributeType.energy) or 0
                                if (tItem.needStrength and tItem.needStrength > 0 and myStr < tItem.needStrength) or
                                   (tItem.needAgility and tItem.needAgility > 0 and myAgi < tItem.needAgility) or
                                   (tItem.needEnergy and tItem.needEnergy > 0 and myEne < tItem.needEnergy) then
                                    isPointEnoughToWear = false
                                end
                            end
                        end

                        if isPointEnoughToWear then
                            -- A. Kiểm tra tăng lực chiến thông thường
                            if _G.RoleEquipUtility.CanUpFight then
                                local state = _G.RoleEquipUtility.CanUpFight(item)
                                if state == (_G.EquipUpState and _G.EquipUpState.CanWearUpFight or 1) then
                                    canWear = true
                                end
                            end

                            -- B. Kiểm tra Bậc (equipClass) hoặc Phẩm chất (quality) nếu CanUpFight chưa nhận diện do đồ cũ đang mang +15
                            if not canWear then
                                if not oldEquip then
                                    -- Vị trí này đang trống (ví dụ Khiên DW hoặc Vũ khí phụ) -> Mặc ngay!
                                    canWear = true
                                elseif item.tblEquip and oldEquip.tblEquip then
                                    local newClass = item.tblEquip.equipClass or 0
                                    local oldClass = oldEquip.tblEquip.equipClass or 0
                                    local newQuality = (item.tblItem and item.tblItem.quality) or 0
                                    local oldQuality = (oldEquip.tblItem and oldEquip.tblItem.quality) or 0
                                    if newClass > oldClass then
                                        canWear = true
                                    elseif newClass == oldClass and newQuality > oldQuality then
                                        canWear = true
                                    end
                                end
                            end
                        end

                        if canWear then
                            local isNeedTransfer = false
                            if oldEquip and _G.MeEquipController and _G.MeEquipController.IsCanTransfer then
                                isNeedTransfer = _G.MeEquipController.IsCanTransfer(oldEquip, item, canPos)
                            end

                            if isNeedTransfer and oldEquip and _G.NetManager and _G.EquipMessage then
                                local intensifyMaxLevel, addMaxLevel = 15, 15
                                pcall(function()
                                    if _G.MeEquipController and _G.MeEquipController.GetEquipIntensifyAndAddMaxLevel then
                                        intensifyMaxLevel, addMaxLevel = _G.MeEquipController.GetEquipIntensifyAndAddMaxLevel(item)
                                    end
                                end)
                                Log(string.format("[Trang Bị] : Kế thừa cường hóa (%s +%d -> %s) & Mặc lên người!", 
                                    tostring(oldEquip.name or "Đồ cũ"), oldEquip.intensify or 0, iName), true)
                                _G.NetManager.Send(_G.EquipMessage.ReqEquipTransfer, {
                                    equipId = item.id,
                                    traEquipId = oldEquip.id,
                                    type = { 1, 2, 3 },
                                    maxIntensify = intensifyMaxLevel or 15,
                                    maxAdditional = addMaxLevel or 15
                                })
                                if canPos then
                                    _G.NetManager.Send(_G.EquipMessage.ReqPutOnTheEquip, {
                                        position = canPos,
                                        equipId = item.id
                                    })
                                end
                            else
                                Log(string.format("[Trang Bị] : Đang mặc món đồ xịn [%s]...", iName), true)
                                if canPos and _G.NetManager and _G.EquipMessage then
                                    _G.NetManager.Send(_G.EquipMessage.ReqPutOnTheEquip, {
                                        position = canPos,
                                        equipId = item.id
                                    })
                                end
                            end

                            if _G.RoleEquipUtility.OnWearEquip then
                                pcall(function() _G.RoleEquipUtility.OnWearEquip(item) end)
                            end
                            SaveOutput()
                        end
                    end
                end
            end
        end
        
        -- 3. Xử lý popup Chuyển Trang Bị nếu còn mở
        local transferUI = _G.UIManager and _G.UIID and _G.UIID.Equip_ZhuanyiFastUI and _G.UIManager.GetUiByName(_G.UIID.Equip_ZhuanyiFastUI)
        if transferUI and ((transferUI.root and transferUI.root.activeInHierarchy) or (transferUI.btn_confirm and not IsObjectNil(transferUI.btn_confirm) and transferUI.btn_confirm.gameObject and transferUI.btn_confirm.gameObject.activeInHierarchy)) then
            pcall(function()
                local oldItem = transferUI.oldItem or (_G.ForgeData and _G.ForgeData.EquipTransferMain)
                local newItem = transferUI.newItem or (_G.ForgeData and _G.ForgeData.EquipTransferSecond)

                local canWearNewItem = false
                if newItem and _G.RoleEquipUtility and _G.RoleEquipUtility.CheckUseItem then
                    local ok, _ = _G.RoleEquipUtility.CheckUseItem(newItem, (_G.CheckUseItemWay and _G.CheckUseItemWay.NotAddPoint) or 1)
                    if ok == true then canWearNewItem = true end
                end
                if not canWearNewItem then
                    if transferUI.btn_closeBgOnClick then transferUI:btn_closeBgOnClick()
                    elseif _G.UIManager then
                        if _G.UIID and _G.UIID.Equip_ZhuanyiFastUI then _G.UIManager.Hide(_G.UIID.Equip_ZhuanyiFastUI) end
                        _G.UIManager.Hide("Equip_ZhuanyiFastUI")
                    end
                    Log("[Chuyển Cường Hóa] : Hủy kế thừa vì đồ mới chưa đủ điểm tiềm năng để mặc (Bảo vệ đồ cũ)!", false)
                    return
                end

                if oldItem and newItem and oldItem.id and newItem.id and _G.NetManager and _G.EquipMessage then
                    local intensifyMaxLevel, addMaxLevel = 15, 15
                    pcall(function()
                        if _G.MeEquipController and _G.MeEquipController.GetEquipIntensifyAndAddMaxLevel then
                            intensifyMaxLevel, addMaxLevel = _G.MeEquipController.GetEquipIntensifyAndAddMaxLevel(newItem)
                        end
                    end)
                    _G.NetManager.Send(_G.EquipMessage.ReqEquipTransfer, {
                        equipId = newItem.id,
                        traEquipId = oldItem.id,
                        type = { 1, 2, 3 },
                        maxIntensify = intensifyMaxLevel or 15,
                        maxAdditional = addMaxLevel or 15
                    })
                    if transferUI.args and transferUI.args.position then
                        _G.NetManager.Send(_G.EquipMessage.ReqPutOnTheEquip, {
                            position = transferUI.args.position,
                            equipId = newItem.id
                        })
                    end
                end
                if transferUI.btn_confirmOnClick and transferUI.btn_confirm then transferUI:btn_confirmOnClick(transferUI.btn_confirm) end
                if transferUI.btn_closeBgOnClick then
                    transferUI:btn_closeBgOnClick()
                elseif _G.UIManager then
                    if _G.UIID and _G.UIID.Equip_ZhuanyiFastUI then _G.UIManager.Hide(_G.UIID.Equip_ZhuanyiFastUI) end
                    _G.UIManager.Hide("Equip_ZhuanyiFastUI")
                end
                Log("[Chuyển Cường Hóa] : Đã chuyển cấp cường hóa sang trang bị mới", true)
            end)
        end
    end)
end
_G.AutoEquipBetterItems = AutoEquipBetterItems

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG NÂNG CẤP ĐỀU HUỲNH THẠCH (+1 -> +2 -> +3... -> +15)
-- Mô tả: Tự động quét toàn bộ các lỗ khảm Huỳnh Thạch trên tất cả các món đồ đang mặc.
--        Nâng cấp đều từng bậc cho đến khi hết Mảnh Thủy Huỳnh Thạch / Vàng Khoá hoặc đạt maxTargetLvl.
-- =========================================================================
_G.AutoEvenUpgradeGemsRunning = false

-- Lắng nghe phản hồi nâng cấp Huỳnh Thạch từ Server
pcall(function()
    if _G.EventManager and _G.Event and _G.Event.GemIndexDataChangeEffect then
        _G.EventManager.RegistEvent(_G.Event.GemIndexDataChangeEffect, function(id, msg)
            if msg and msg.gemIndex then
                Log(string.format(">>> [SERVER CONFIRM]: Huỳnh Thạch index %s nâng cấp %s! <<<", 
                    tostring(msg.gemIndex), tostring(msg.success and "THÀNH CÔNG" or "THẤT BẠI")), true)
                SaveOutput()
            end
        end, nil)
    end
end)

local function GetEquipIndexExtraManager()
    local gMgr = _G.gameMgr or gameMgr
    if gMgr and gMgr.GetAvatarManager and gMgr:GetAvatarManager() and gMgr:GetAvatarManager().GetMainPlayer and gMgr:GetAvatarManager():GetMainPlayer().GetEquipManager then
        local eqMgr = gMgr:GetAvatarManager():GetMainPlayer():GetEquipManager()
        if eqMgr and eqMgr.GetEquipIndexExtraDataManager then
            return eqMgr:GetEquipIndexExtraDataManager()
        end
    end
    return nil
end

local function GetAllEquippedGemsList()
    local gemList = {}
    pcall(function()
        local equipIndexExtraMgr = GetEquipIndexExtraManager()
        if not equipIndexExtraMgr then
            Log("-> [HUỲNH THẠCH DIAG]: Không tìm thấy EquipIndexExtraDataManager!")
            return gemList
        end

        local equipOrderList = (_G.ClientTable and _G.ClientTable.cfg_Item_stone_configManager and _G.ClientTable.cfg_Item_stone_configManager.GetHaveGemEquipIndexOrderList and _G.ClientTable.cfg_Item_stone_configManager:GetHaveGemEquipIndexOrderList())
        if not equipOrderList or #equipOrderList == 0 then
            equipOrderList = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }
        end

        for _, equipIndex in ipairs(equipOrderList) do
            local equipIndexData = equipIndexExtraMgr:GetEquipIndexData(equipIndex)
            if equipIndexData then
                -- [QUY TẮC BẮT BUỘC]: Vị trí trang bị phải CÓ ĐỒ ĐANG MẶC thì mới nâng được Huỳnh Thạch
                -- Tránh trường hợp slot 5 (Khiên/Vũ khí phụ) bị trống khiến Server từ chối và sinh vòng lặp vô tận
                local equipItem = equipIndexData:GetEquipItemData()
                if equipItem ~= nil then
                    local gListData = equipIndexData:GetGemListData()
                    if gListData and gListData.AnalysisState ~= false then
                        local list = gListData:GetGemList()
                        if list then
                            for _, gemData in pairs(list) do
                                if gemData and gemData.stoneCellInfo and gemData.stoneCellInfo.inlayIndex then
                                    local stoneName = (gemData.stoneTbl and gemData.stoneTbl.name) or ("Huỳnh Thạch " .. tostring(gemData.stoneCellInfo.inlayIndex))
                                    local curLvl = gemData.stoneLevel or 0
                                    table.insert(gemList, {
                                        gem = gemData,
                                        inlayIndex = gemData.stoneCellInfo.inlayIndex,
                                        equipIndex = equipIndex,
                                        level = curLvl,
                                        name = stoneName
                                    })
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
    return gemList
end

AutoEvenUpgradeGems = function(maxTargetLvl, onFinished)
    -- Kiểm tra trạng thái Bot: nếu đã tạm dừng hoặc tắt bot (và không ở chế độ Farm KC) thì không chạy
    if not _G.Bot_Running or _G.Bot_PauseTask then
        if onFinished then onFinished() end
        return
    end

    local pMe = _G.RoleManager and _G.RoleManager.me
    local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
    if curLvl < 60 then
        -- [QUY TẮC HUỲNH THẠCH]: Chỉ mở khóa và kích hoạt khi nhân vật đạt Level >= 60
        if onFinished then onFinished() end
        return
    end

    if _G.AutoEvenUpgradeGemsRunning then
        return
    end
    maxTargetLvl = maxTargetLvl or 15
    _G.AutoEvenUpgradeGemsRunning = true

    -- Tự động mở các rương quà/rương nguyên liệu chứa Huỳnh Thạch trong túi nếu có
    pcall(function()
        if _G.BagInfoData and _G.BagInfoData.GetTotalBag then
            local bag = _G.BagInfoData.GetTotalBag()
            if bag then
                for _, item in pairs(bag) do
                    if item and item.tblItem then
                        local t = item.tblItem.type
                        local ro = item.tblItem.rightOperate
                        local uParam = tostring(item.tblItem.useParam or "")
                        local iName = tostring(item.tblItem.name or "")
                        if (t == 5 or ro == 2 or ro == 25) and (uParam:find("603501") or iName:find("Huỳnh Thạch") or iName:find("Rương Ngọc") or iName:find("Quà Cấp")) then
                            if _G.networkRequest and _G.networkRequest.ReqUseItem then
                                _G.networkRequest.ReqUseItem(item.count or 1, item.id)
                            elseif _G.NetManager and _G.BagMessage and _G.BagMessage.ReqUseItem then
                                _G.NetManager.Send(_G.BagMessage.ReqUseItem, { itemId = item.id, count = item.count or 1, clientParams = {} })
                            end
                        end
                    end
                end
            end
        end
    end)

    -- Đồng bộ trạng thái Cell nếu cần
    pcall(function()
        if _G.networkRequest and _G.networkRequest.ReqLightStoneCellState then
            _G.networkRequest.ReqLightStoneCellState()
        elseif _G.NetManager and _G.BagMessage and _G.BagMessage.ReqLightStoneCellState then
            _G.NetManager.Send(_G.BagMessage.ReqLightStoneCellState)
        end
    end)

    -- Kiểm tra số lượng nguyên liệu trong túi
    local shardCount = 0
    local goldCount = 0
    pcall(function()
        if _G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId then
            shardCount = _G.BagInfoData.GetItemTotalCountByItemId(6000641) -- Mảnh Thủy Huỳnh Thạch
            goldCount = _G.BagInfoData.GetItemTotalCountByItemId(1000021)  -- Vàng Khoá
            if goldCount == 0 and _G.BagInfoData.GetItemTotalCountByItemId(1001) then
                goldCount = _G.BagInfoData.GetItemTotalCountByItemId(1001)
            end
        end
    end)

    Log(string.format("-> [HUỲNH THẠCH CHECK]: Nguyên liệu hiện có: Mảnh Thủy Huỳnh Thạch = %d | Vàng = %d", shardCount, goldCount), true)
    SaveOutput()

    local function DoUpgradeGemsRoutine()
        local upgradeCount = 0
        local equipIndexExtraMgr = GetEquipIndexExtraManager()
        local attemptedCounts = {}

        while true do
            -- [KIỂM TRA TẠM DỪNG]: Nếu bot bị tạm dừng hoặc tắt (và không ở Farm KC), ngắt vòng lặp ngay lập tức!
            if not _G.Bot_Running or _G.Bot_PauseTask then
                Log("-> [HUỲNH THẠCH]: Dừng tiến trình nâng ngọc do Bot tạm dừng!", false)
                break
            end

            if equipIndexExtraMgr and equipIndexExtraMgr.ResetGemCalculate then
                equipIndexExtraMgr:ResetGemCalculate()
            end

            local gemList = GetAllEquippedGemsList()
            if #gemList == 0 then
                if upgradeCount == 0 then
                    Log("-> [HUỲNH THẠCH]: Không tìm thấy danh sách lỗ khảm Huỳnh Thạch hợp lệ trên đồ đang mặc!", false)
                end
                break
            end

            local candidate = nil
            local minLvl = 9999
            local lackReason = ""

            for _, entry in ipairs(gemList) do
                local lvl = entry.level or 0
                local targetIdx = entry.inlayIndex
                -- Bỏ qua nếu viên này đã thử 2 lần trong chu kỳ mà Server không nâng cấp thành công
                if lvl < maxTargetLvl and entry.gem and (attemptedCounts[targetIdx] or 0) < 2 then
                    local canUp = false
                    if entry.gem.IsCanUpLevel then
                        canUp = entry.gem:IsCanUpLevel()
                    end

                    if canUp then
                        if lvl < minLvl then
                            minLvl = lvl
                            candidate = entry
                        end
                    else
                        if #lackReason == 0 and entry.gem.GetUpLackCostItemId then
                            local lackItem = entry.gem:GetUpLackCostItemId()
                            if lackItem then
                                lackReason = string.format("Thiếu nguyên liệu ID %s (cần %s)", tostring(lackItem.itemId), tostring(lackItem.count))
                            elseif entry.gem.CheckCondition and not entry.gem:CheckCondition() then
                                lackReason = "Chưa đủ điều kiện kích hoạt lỗ khảm"
                            elseif entry.gem.CheckIsMaxLevel and entry.gem:CheckIsMaxLevel() then
                                lackReason = "Đã đạt cấp tối đa"
                            end
                        end
                    end
                end
            end

            if not candidate then
                if upgradeCount == 0 then
                    local msg = "Không có viên nào đủ điều kiện nâng cấp"
                    if #lackReason > 0 then msg = msg .. " (" .. lackReason .. ")" end
                    Log("-> [HUỲNH THẠCH]: " .. msg, true)
                end
                break
            end

            local curLvl = candidate.level or 0
            local targetIndex = candidate.inlayIndex
            attemptedCounts[targetIndex] = (attemptedCounts[targetIndex] or 0) + 1

            pcall(function()
                if _G.networkRequest and _G.networkRequest.ReqLightStoneLevelUp then
                    _G.networkRequest.ReqLightStoneLevelUp(targetIndex)
                elseif _G.NetManager and _G.BagMessage and _G.BagMessage.ReqLightStoneLevelUp then
                    _G.NetManager.Send(_G.BagMessage.ReqLightStoneLevelUp, { index = targetIndex })
                end
            end)
            upgradeCount = upgradeCount + 1
            Log(string.format("-> [NÂNG HUỲNH THẠCH]: %s (Index: %d | Lv.%d -> Lv.%d)", candidate.name, targetIndex, curLvl, curLvl + 1), true)
            SaveOutput()

            if Coroutine and Coroutine.Wait then
                Coroutine.Wait(0.3)
            end
        end

        if upgradeCount > 0 then
            Log(string.format(">>> [HUỲNH THẠCH]: Đã xử lý nâng cấp %d viên ngọc! <<<", upgradeCount), true)
        else
            Log(">>> [HUỲNH THẠCH]: Đã xử lý <<<", false)
        end
        SaveOutput()
        _G.AutoEvenUpgradeGemsRunning = false
        if onFinished then pcall(onFinished) end
    end

    if Coroutine and Coroutine.Start then
        Coroutine.Start(DoUpgradeGemsRoutine)
    else
        local upTimer = nil
        local count = 0
        local equipIndexExtraMgr = GetEquipIndexExtraManager()
        local attemptedCounts = {}

        upTimer = Timer.StartLoop(0.3, -1, function()
            if not _G.Bot_Running or _G.Bot_PauseTask then
                if upTimer then Timer.Stop(upTimer) end
                _G.AutoEvenUpgradeGemsRunning = false
                return
            end

            if equipIndexExtraMgr and equipIndexExtraMgr.ResetGemCalculate then
                equipIndexExtraMgr:ResetGemCalculate()
            end

            local gemList = GetAllEquippedGemsList()
            local candidate = nil
            local minLvl = 9999
            local lackReason = ""

            for _, entry in ipairs(gemList) do
                local lvl = entry.level or 0
                local targetIdx = entry.inlayIndex
                if lvl < maxTargetLvl and entry.gem and (attemptedCounts[targetIdx] or 0) < 2 then
                    local canUp = false
                    if entry.gem.IsCanUpLevel then
                        canUp = entry.gem:IsCanUpLevel()
                    end

                    if canUp then
                        if lvl < minLvl then
                            minLvl = lvl
                            candidate = entry
                        end
                    else
                        if #lackReason == 0 and entry.gem.GetUpLackCostItemId then
                            local lackItem = entry.gem:GetUpLackCostItemId()
                            if lackItem then
                                lackReason = string.format("Thiếu nguyên liệu ID %s (cần %s)", tostring(lackItem.itemId), tostring(lackItem.count))
                            elseif entry.gem.CheckCondition and not entry.gem:CheckCondition() then
                                lackReason = "Chưa đủ điều kiện kích hoạt lỗ khảm"
                            elseif entry.gem.CheckIsMaxLevel and entry.gem:CheckIsMaxLevel() then
                                lackReason = "Đã đạt cấp tối đa"
                            end
                        end
                    end
                end
            end

            if not candidate then
                if upTimer then Timer.Stop(upTimer) end
                _G.AutoEvenUpgradeGemsRunning = false
                if count > 0 then
                    Log(string.format(">>> [HUỲNH THẠCH]: Đã xử lý nâng cấp %d viên ngọc! <<<", count), true)
                else
                    Log(">>> [HUỲNH THẠCH]: Đã xử lý <<<", false)
                end
                SaveOutput()
                if onFinished then pcall(onFinished) end
                return
            end

            local curLvl = candidate.level or 0
            local targetIndex = candidate.inlayIndex
            attemptedCounts[targetIndex] = (attemptedCounts[targetIndex] or 0) + 1

            pcall(function()
                if _G.networkRequest and _G.networkRequest.ReqLightStoneLevelUp then
                    _G.networkRequest.ReqLightStoneLevelUp(targetIndex)
                elseif _G.NetManager and _G.BagMessage and _G.BagMessage.ReqLightStoneLevelUp then
                    _G.NetManager.Send(_G.BagMessage.ReqLightStoneLevelUp, { index = targetIndex })
                end
            end)
            count = count + 1
            Log(string.format("-> [NÂNG HUỲNH THẠCH]: %s (Index: %d | Lv.%d -> Lv.%d)", candidate.name, targetIndex, curLvl, curLvl + 1), true)
            SaveOutput()
        end)
    end
end
_G.AutoEvenUpgradeGems = AutoEvenUpgradeGems

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG MUA BÌNH MÁU & BÌNH MANA KHI THIẾU
-- Mô tả: Kiểm tra số lượng bình Máu & Mana trong túi. Nếu túi đồ chưa đồng bộ (0 vật phẩm),
--        hoãn kiểm tra để tránh mua nhầm khi mới đăng nhập game.
-- =========================================================================
local function GetPotionCountsAndShopGoods()
    local totalHp = 0
    local totalMp = 0
    local isBagReady = false

    local hpItemIds = {
        [3000010] = true, [3000020] = true, [3000030] = true, [3000040] = true,
        [3001010] = true, [3001020] = true, [3001030] = true,
        [3001040] = true, [3001050] = true, [3001060] = true,
        [3001070] = true, [3001080] = true, [3001090] = true
    }
    local mpItemIds = {
        [3000050] = true, [3000060] = true, [3000070] = true,
        [3002010] = true, [3002020] = true, [3002030] = true,
        [3002040] = true, [3002050] = true, [3002060] = true, [3002070] = true, [3002080] = true, [3002090] = true
    }

    pcall(function()
        if _G.BagInfoData and _G.BagInfoData.TotalItems then
            local totalItemCount = 0
            for _, item in pairs(_G.BagInfoData.TotalItems) do
                if item then
                    totalItemCount = totalItemCount + 1
                    local iid = item.itemId or (item.tblItem and item.tblItem.id) or (item.data and item.data.itemId) or 0
                    local count = item.count or (item.data and item.data.count) or 1
                    local nameStr = tostring((item.tblItem and item.tblItem.name) or item.name or "")
                    if hpItemIds[iid] or (_G.BagInfoData.RedMedicineItemIds and table.contains(_G.BagInfoData.RedMedicineItemIds, iid)) then
                        totalHp = totalHp + count
                    elseif mpItemIds[iid] or (_G.BagInfoData.BlueMedicineItemIds and table.contains(_G.BagInfoData.BlueMedicineItemIds, iid)) then
                        totalMp = totalMp + count
                    elseif item.tblItem and not string.find(nameStr, "EXP") then
                        if string.find(nameStr, "Máu") or string.find(nameStr, "Chữa Trị") or string.find(nameStr, "Trị Liệu") or string.find(nameStr, "Hồi Phục") or string.find(nameStr, "HP") then
                            totalHp = totalHp + count
                        elseif string.find(nameStr, "MP") or string.find(nameStr, "Mana") or string.find(nameStr, "Ma Pháp") then
                            totalMp = totalMp + count
                        end
                    end
                end
            end

            -- Nếu trong túi có ít nhất 1 vật phẩm, tức túi đồ đã được máy chủ đồng bộ dữ liệu xong
            if totalItemCount > 0 then
                isBagReady = true
            end
        end

        if isBagReady and _G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId then
            local apiHp, apiMp = 0, 0
            if _G.BagInfoData.RedMedicineItemIds then
                for _, rId in ipairs(_G.BagInfoData.RedMedicineItemIds) do
                    apiHp = apiHp + (_G.BagInfoData.GetItemTotalCountByItemId(rId) or 0)
                end
            end
            if apiHp > totalHp then totalHp = apiHp end
            if _G.BagInfoData.BlueMedicineItemIds then
                for _, bId in ipairs(_G.BagInfoData.BlueMedicineItemIds) do
                    apiMp = apiMp + (_G.BagInfoData.GetItemTotalCountByItemId(bId) or 0); if apiMp > totalMp then totalMp = apiMp end
                end
            end
        end
    end)

    local bestHpGood = nil
    local bestMpGood = nil

    pcall(function()
        local shopList = nil
        if _G.ShopData and _G.ShopData.GetPortableShopInfo then
            shopList = _G.ShopData.GetPortableShopInfo()
        end

        if not shopList or #shopList == 0 then
            if _G.ClientTable and _G.ClientTable.cfg_Item_buyManager and _G.ClientTable.cfg_Item_buyManager.GetDic then
                local allBuy = _G.ClientTable.cfg_Item_buyManager:GetDic()
                shopList = {}
                for _, sc in pairs(allBuy) do
                    if sc.type == 0 and (_G.ConditionManager == nil or _G.ConditionManager.Check4D == nil or _G.ConditionManager.Check4D(sc.showCondition) or string.isNullOrEmpty(sc.showCondition)) then
                        table.insert(shopList, sc)
                    end
                end
            end
        end

        if shopList then
            for _, shop in ipairs(shopList) do
                if shop and shop.reward then
                    local parts = string.split(shop.reward, "#")
                    local rewId = tonumber(parts[1])
                    local packCount = tonumber(parts[2]) or 30
                    if hpItemIds[rewId] or (_G.BagInfoData and _G.BagInfoData.RedMedicineItemIds and table.contains(_G.BagInfoData.RedMedicineItemIds, rewId)) then
                        if not bestHpGood or rewId > bestHpGood.itemId or (rewId == bestHpGood.itemId and packCount < bestHpGood.packCount) then bestHpGood = { goodId = shop.id, itemId = rewId, packCount = packCount, shop = shop } end
                    elseif mpItemIds[rewId] or (_G.BagInfoData and _G.BagInfoData.BlueMedicineItemIds and table.contains(_G.BagInfoData.BlueMedicineItemIds, rewId)) then
                        if not bestMpGood or rewId > bestMpGood.itemId or (rewId == bestMpGood.itemId and packCount < bestMpGood.packCount) then bestMpGood = { goodId = shop.id, itemId = rewId, packCount = packCount, shop = shop } end
                    end
                end
            end
        end
    end)

    pcall(function()
        if isBagReady and _G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId then
            if bestHpGood and bestHpGood.itemId then
                local cHp = 0
                for hId, _ in pairs(hpItemIds) do cHp = cHp + (_G.BagInfoData.GetItemTotalCountByItemId(hId) or 0) end
                if cHp > totalHp then totalHp = cHp end
            end
            if bestMpGood and bestMpGood.itemId then
                local cMp = 0
                for mId, _ in pairs(mpItemIds) do cMp = cMp + (_G.BagInfoData.GetItemTotalCountByItemId(mId) or 0) end
                if cMp > totalMp then totalMp = cMp end
            end
        end
    end)
    return totalHp, totalMp, bestHpGood, bestMpGood, isBagReady
end

_G.LastPotionBuyTime = _G.LastPotionBuyTime or 0
AutoBuyPotionsIfLow = function(targetMinCount, targetRefillCount)
    targetMinCount = targetMinCount or 50
    targetRefillCount = targetRefillCount or 200

    local nowSec = os.time()
    if nowSec - _G.LastPotionBuyTime < 180 then
        return
    end

    pcall(function()
        local totalHp, totalMp, bestHpGood, bestMpGood, isBagReady = GetPotionCountsAndShopGoods()
        
        -- BẢO VỆ AN TOÀN: Nếu túi đồ chưa tải xong từ server -> Không mua để tránh nhận nhầm là 0 bình
        if not isBagReady then
            Log("-> [AUTO MUA THUỐC]: Dữ liệu túi đồ (BagInfoData) chưa tải xong -> Bỏ qua kiểm tra mua!", false)
            return
        end

        local didBuy = false

        if totalHp < targetMinCount and totalHp < targetRefillCount and bestHpGood then
            local needed = math.max(0, targetRefillCount - totalHp)
            local packCount = bestHpGood.packCount or 30
            local buyPacks = math.ceil(needed / packCount)
            if buyPacks > 0 then
                didBuy = true
                Log(string.format(">>> [MUA THUỐC]: Đã mua %d bình Máu <<<", buyPacks * packCount), true)
                if _G.networkRequest and _G.networkRequest.ReqBuy then
                    _G.networkRequest.ReqBuy(bestHpGood.goodId, buyPacks)
                elseif _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                    _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, { goodId = bestHpGood.goodId, buyCount = buyPacks })
                end
            end
        end

        if totalMp < targetMinCount and totalMp < targetRefillCount and bestMpGood then
            local needed = math.max(0, targetRefillCount - totalMp)
            local packCount = bestMpGood.packCount or 30
            local buyPacks = math.ceil(needed / packCount)
            if buyPacks > 0 then
                didBuy = true
                Log(string.format(">>> [MUA THUỐC]: Đã mua %d bình Mana <<<", buyPacks * packCount), true)
                if _G.networkRequest and _G.networkRequest.ReqBuy then
                    _G.networkRequest.ReqBuy(bestMpGood.goodId, buyPacks)
                elseif _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                    _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, { goodId = bestMpGood.goodId, buyCount = buyPacks })
                end
            end
        end

        if didBuy then
            _G.LastPotionBuyTime = nowSec
            SaveOutput()
        end

        DismissBlockers()
    end)
end
_G.AutoBuyPotionsIfLow = AutoBuyPotionsIfLow

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG NHẬN THƯỞNG SỰ KIỆN MỞ SERVER (AUTO CLAIM OPENING SERVER REWARDS)
-- Mô tả: Tự động truy vấn và nhận chuẩn xác 100% các mốc quà mở server (First Drop, First Blood,
--        Đấu Trường Cấp, Cường Hóa, Trác Việt, Treo Thưởng Boss...) dựa trên dữ liệu thực từ Server.
--        - CHỈ GỬI LỆNH NHẬN KHI: isCanGet (đã đạt) & roleCount == 0 (chưa nhận) & systemCount < limit (còn suất).
--        - Đa cơ chế bắt dữ liệu: Hook NetManager, Hook CommercializeData.EquipFirstRed, và quét trực tiếp UI nếu mở.
--        - Hoàn toàn loại bỏ việc spam ID cứng gây lỗi "Số lần nhận không đủ" hay "Chưa hoàn thành nhiệm vụ".
-- =========================================================================
_G.ClaimedOpeningGiftsCache = _G.ClaimedOpeningGiftsCache or {}
_G.ClaimedSevenDaySignDate = _G.ClaimedSevenDaySignDate or {}

local function ClaimOpeningGiftsFromTaskInfo(taskInfo)
    if not taskInfo then return end
    pcall(function()
        for _, task in pairs(taskInfo) do
            if task and task.taskId and task.giftInfo and task.giftInfo[1] then
                local gInfo = task.giftInfo[1]
                local roleCount = tonumber(gInfo.roleCount) or 0
                
                -- 1. Điều kiện tiên quyết: Server xác nhận đã đạt yêu cầu (hỗ trợ cả boolean, number 1, string '1')
                local canGetVal = gInfo.canGet
                local isCanGet = (canGetVal == true or canGetVal == 1 or canGetVal == "1" or (type(canGetVal) == "number" and canGetVal > 0))
                
                if isCanGet and roleCount == 0 then
                    local taskIdNum = tonumber(task.taskId)
                    -- 2. Tra cứu cấu hình cfg_Commerce_1 để lấy giftId
                    local commerce = _G.ClientTable and _G.ClientTable.cfg_Commerce_1Manager and _G.ClientTable.cfg_Commerce_1Manager:TryGetValue(taskIdNum, "id")
                    if not commerce and _G.ConfigManager and _G.ConfigManager.FindConfigs then
                        local cfgs = _G.ConfigManager.FindConfigs("cfg_Commerce_1", "id", taskIdNum)
                        commerce = cfgs and cfgs[1]
                    end

                    local giftId = commerce and tonumber(commerce.giftId)
                    if giftId and giftId > 0 and not _G.ClaimedOpeningGiftsCache[giftId] then
                        -- 3. Kiểm tra giới hạn toàn Server (nếu có)
                        local canClaimServer = true
                        local serCount = tonumber(gInfo.systemCount) or 0
                        local giftCfg = _G.ClientTable and _G.ClientTable.cfg_Gift_giftManager and _G.ClientTable.cfg_Gift_giftManager:TryGetValue(giftId, "id")
                        if not giftCfg and _G.ConfigManager and _G.ConfigManager.FindConfigs then
                            local gcfgs = _G.ConfigManager.FindConfigs("cfg_Gift_gift", "id", giftId)
                            giftCfg = gcfgs and gcfgs[1]
                        end

                        if giftCfg and giftCfg.severCountKey and giftCfg.severCountKey ~= 0 then
                            local countCfg = _G.ClientTable and _G.ClientTable.cfg_Count_countManager and _G.ClientTable.cfg_Count_countManager:TryGetValue(giftCfg.severCountKey, "key")
                            if not countCfg and _G.ConfigManager and _G.ConfigManager.FindConfigs then
                                local ccfgs = _G.ConfigManager.FindConfigs("cfg_Count_count", "key", giftCfg.severCountKey)
                                countCfg = ccfgs and ccfgs[1]
                            end
                            if countCfg and countCfg.refreshCountLimit then
                                local serLimit = tonumber(countCfg.refreshCountLimit) or 0
                                if serLimit > 0 and serCount >= serLimit then
                                    canClaimServer = false
                                end
                            end
                        end

                        -- 4. Đủ điều kiện 100% -> Gửi gói tin nhận thưởng
                        if canClaimServer then
                            _G.ClaimedOpeningGiftsCache[giftId] = true
                            Log(string.format(">>> [SỰ KIỆN MỞ SV]: Nhận thưởng mốc Task %s (Gift ID: %s) <<<", tostring(task.taskId), tostring(giftId)), true)
                            SaveOutput()
                            if _G.networkRequest and _G.networkRequest.ReqGetGift then
                                _G.networkRequest.ReqGetGift({ giftId })
                            elseif _G.NetManager and _G.RechargeMessage and _G.RechargeMessage.ReqGetGift then
                                _G.NetManager.Send(_G.RechargeMessage.ReqGetGift, { id = { giftId } })
                            end
                        end
                    end
                end
            end
        end
    end)
end
_G.ClaimOpeningGiftsFromTaskInfo = ClaimOpeningGiftsFromTaskInfo

-- Hook 1: Hook trực tiếp vào CommercializeData.EquipFirstRed (chuyên biệt cho First Drop)
pcall(function()
    if _G.CommercializeData and not _G.CommercializeData._Orig_EquipFirstRed then
        _G.CommercializeData._Orig_EquipFirstRed = _G.CommercializeData.EquipFirstRed
        _G.CommercializeData.EquipFirstRed = function(data)
            pcall(function() if _G.CommercializeData._Orig_EquipFirstRed then _G.CommercializeData._Orig_EquipFirstRed(data) end end)
            pcall(function()
                if data and data.taskInfo then
                    ClaimOpeningGiftsFromTaskInfo(data.taskInfo)
                end
            end)
        end
    end
end)

-- Hook 2: Đăng ký trực tiếp vào NetManager cho gói ResGetCommercialActivityInfo
pcall(function()
    if _G.NetManager and _G.NetManager.Regist and _G.CommerceMessage and _G.CommerceMessage.ResGetCommercialActivityInfo then
        _G.NetManager.Regist(_G.CommerceMessage.ResGetCommercialActivityInfo, function(_, data)
            pcall(function()
                if data and data.taskInfo then
                    ClaimOpeningGiftsFromTaskInfo(data.taskInfo)
                end
            end)
        end)
    end
end)

local AutoClaimNewServerRewards
AutoClaimNewServerRewards = function(onFinished)
    pcall(function()
        -- 1. Nếu UI Commercialization_FirstActivityUI đang mở -> Nhận ngay các mốc sáng & tự động đóng sau 1.5s
        local ui = _G.UIManager and (_G.UIManager.GetUiByName("Commercialization_FirstActivityUI") or (_G.UIID and _G.UIID.Commercialization_FirstActivityUI and _G.UIManager.GetUiByName(_G.UIID.Commercialization_FirstActivityUI)))
        if ui then
            -- Quét nhanh danh sách ShowEquipFirstInfo nếu có sẵn trên UI
            if ui.ShowEquipFirstInfo then
                pcall(function()
                    for _, groupData in pairs(ui.ShowEquipFirstInfo) do
                        if type(groupData) == "table" then
                            for _, itemData in pairs(groupData) do
                                if itemData and itemData.Msg and itemData.Msg.giftInfo and itemData.Msg.giftInfo[1] then
                                    local gInfo = itemData.Msg.giftInfo[1]
                                    local isCanGet = (gInfo.canGet == true or gInfo.canGet == 1 or gInfo.canGet == "1")
                                    local roleCount = tonumber(gInfo.roleCount) or 0
                                    local giftId = itemData.taskgift and itemData.taskgift.id
                                    if isCanGet and roleCount == 0 and giftId and not _G.ClaimedOpeningGiftsCache[giftId] then
                                        _G.ClaimedOpeningGiftsCache[giftId] = true
                                        Log(string.format(">>> [SỰ KIỆN MỞ SV]: Nhận thưởng First Drop (Gift ID: %s) <<<", tostring(giftId)), true)
                                        SaveOutput()
                                        if _G.NetManager and _G.RechargeMessage and _G.RechargeMessage.ReqGetGift then
                                            _G.NetManager.Send(_G.RechargeMessage.ReqGetGift, { id = { giftId } })
                                        end
                                    end
                                end
                            end
                        end
                    end
                end)
            end

            Timer.Start(1.5, function()
                pcall(function()
                    if _G.UIManager and _G.UIManager.Hide then
                        _G.UIManager.Hide("Commercialization_FirstActivityUI")
                        if _G.UIID and _G.UIID.Commercialization_FirstActivityUI then
                            _G.UIManager.Hide(_G.UIID.Commercialization_FirstActivityUI)
                        end
                    end
                end)
            end)
        end

        -- 2. Gửi truy vấn tuần tự các nhóm sự kiện Mở Server để kích hoạt Server trả về taskInfo
        local OPEN_SERVER_GROUPS = {
            105, -- First Drop (EquipFirstGet)
            106, -- First Blood (BossFirstKill)
            101, -- Đấu Trường Cấp (SportsLevel)
            103, -- Đấu Trường Cường Hóa (SportsIntensify)
            107, -- Đấu Trường Trác Việt (SportsExcellenc)
            248  -- Treo Thưởng Boss (SportsBoss)
        }

        for idx, grpId in ipairs(OPEN_SERVER_GROUPS) do
            Timer.Start(0.12 * idx, function()
                pcall(function()
                    if _G.NetManager and _G.CommerceMessage and _G.CommerceMessage.ReqGetCommercialActivityInfo then
                        _G.NetManager.Send(_G.CommerceMessage.ReqGetCommercialActivityInfo, {
                            icon = _G.CommercializeActivityTab and _G.CommercializeActivityTab.Opening_service or 1,
                            groupId = grpId
                        })
                    end
                end)
            end)
        end

    end)

    if onFinished then
        Timer.Start(1.5, onFinished)
    end
end
_G.AutoClaimNewServerRewards = AutoClaimNewServerRewards

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG NHẬN PHÚC LỢI NGÀY / CỘNG ĐỒNG (DAILY WELFARE AUTO-CLAIM)
-- Mô tả: Tự động nhận 2 mốc quà miễn phí hàng ngày (0đ / 0 KC) trong giao diện "Cộng đồng" (Recharge_WelfareUI):
--        1. Gói Ngày (tog_prizeList): Quà Đăng Nhập (GiftId: 304001, countKey: 4010101)
--        2. Mua Ngay Mỗi Ngày (tog_DirectPurchaseGift): Quà Đăng Nhập (GiftId: 304002, countKey: 4010102)
--        - Sử dụng cờ theo ngày: mỗi ngày chỉ nhận 1 lần, không spam mỗi 30s.
--        - Tự động đóng UI Cộng đồng nếu đang mở để giải phóng màn hình.
-- =========================================================================
_G.ClaimedDailyWelfareDate = _G.ClaimedDailyWelfareDate or {}

local AutoClaimDailyWelfare
AutoClaimDailyWelfare = function(onFinished)
    pcall(function()
        local today = os.date("%Y%m%d")
        local pMe = _G.RoleManager and _G.RoleManager.me
        local roleId = tostring((pMe and pMe.id) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.id) or "default")
        local roleKey = roleId .. "_" .. today

        -- 1. Nếu giao diện Recharge_WelfareUI đang mở trên màn hình -> tự động đóng sau 1.5s
        local welfareUI = _G.UIManager and (_G.UIManager.GetUiByName("Recharge_WelfareUI") or (_G.UIID and _G.UIID.RechargeWelfareUI and _G.UIManager.GetUiByName(_G.UIID.RechargeWelfareUI)))
        if welfareUI then
            Timer.Start(1.5, function()
                pcall(function()
                    if _G.UIManager and _G.UIManager.Hide then
                        _G.UIManager.Hide("Recharge_WelfareUI")
                        if _G.UIID and _G.UIID.RechargeWelfareUI then
                            _G.UIManager.Hide(_G.UIID.RechargeWelfareUI)
                        end
                    end
                end)
            end)
        end

        -- 2. Kiểm tra nếu hôm nay đã nhận rồi thì bỏ qua ngay (không spam)
        if _G.ClaimedDailyWelfareDate[roleKey] then
            if onFinished then onFinished() end
            return
        end

        -- 3. Kiểm tra các countKey xem đã nhận chưa (Chỉ nhận các mốc quà 0đ / 0 KC miễn phí 100%)
        local DAILY_WELFARE_GIFTS = {
            { id = 304001, countKey = 4010101, name = "Gói Ngày" },
            { id = 304002, countKey = 4010102, name = "Mua Ngay Mỗi Ngày" }
        }

        local didSend = false
        for _, gift in ipairs(DAILY_WELFARE_GIFTS) do
            local needClaim = true
            if _G.RefreshData and _G.RefreshData.GetRefreshByKey then
                local ref = _G.RefreshData.GetRefreshByKey(gift.countKey)
                if ref and ref.count and ref.count >= 1 then
                    needClaim = false
                end
            end

            if needClaim then
                didSend = true
                pcall(function()
                    if _G.networkRequest and _G.networkRequest.ReqGetGift then
                        _G.networkRequest.ReqGetGift({ gift.id })
                    elseif _G.NetManager and _G.RechargeMessage and _G.RechargeMessage.ReqGetGift then
                        _G.NetManager.Send(_G.RechargeMessage.ReqGetGift, { id = { gift.id } })
                    end
                end)
            end
        end

        _G.ClaimedDailyWelfareDate[roleKey] = true
        if didSend then
            Log(">>> [PHÚC LỢI NGÀY]: Đã nhận quà đăng nhập & tích nạp ngày! <<<", true)
            SaveOutput()
        end
    end)

    if onFinished then
        Timer.Start(1.0, onFinished)
    end
end
_G.AutoClaimDailyWelfare = AutoClaimDailyWelfare

-- Lắng nghe sự kiện Commer_Openingserinfo từ server để tự động claim bất kỳ mốc mới nào
pcall(function()
    if _G.EventManager and _G.Event and _G.Event.Commer_Openingserinfo then
        _G.EventManager.RegistEvent(_G.Event.Commer_Openingserinfo, function()
            pcall(function()
                local data = _G.CommercializeData and _G.CommercializeData.OpenSercurTogInfo
                if data and data.taskInfo and ClaimOpeningGiftsFromTaskInfo then
                    ClaimOpeningGiftsFromTaskInfo(data.taskInfo)
                end
            end)
        end, nil)
    end
end)

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG DÙNG THẺ ĐẶC QUYỀN 120 PHÚT (ID 60011001)
-- Mô tả: Quét túi đồ nếu tìm thấy Thẻ Đặc Quyền (120 Phút), tự động kích hoạt
--        ngay lập tức để nhận x2 EXP và các thuộc tính buff mạnh mẽ giúp cày cấp nhanh.
-- =========================================================================
local function AutoUsePrivilegeCard()
    pcall(function()
        local foundItem = nil
        local foundInstId = 0
        if _G.BagInfoData and _G.BagInfoData.TotalItems then
            for _, item in pairs(_G.BagInfoData.TotalItems) do
                if item then
                    local iid = item.itemId or (item.tblItem and item.tblItem.id) or (item.data and item.data.itemId) or 0
                    if iid == 60011001 then
                        foundItem = item
                        foundInstId = item.id or (item.data and item.data.id) or iid
                        break
                    end
                end
            end
        end

        if foundItem and foundInstId ~= 0 then
            Log(string.format(">>> [THẺ ĐẶC QUYỀN]: Phát hiện Thẻ Đặc Quyền 120 Phút (InstId: %s) -> Kích hoạt ngay! <<<", tostring(foundInstId)), true)
            SaveOutput()

            if _G.ItemUtility and _G.ItemUtility.UseItem then
                _G.ItemUtility.UseItem({
                    useItemId = foundInstId,
                    configId = 60011001,
                    useCount = 1,
                    itemInfo = foundItem,
                    useParam = (foundItem.tblItem and foundItem.tblItem.useParam) or "23#208#7200"
                })
            end

            if _G.networkRequest and _G.networkRequest.ReqUseItem then
                _G.networkRequest.ReqUseItem(1, foundInstId)
            elseif _G.NetManager and _G.BagMessage and _G.BagMessage.ReqUseItem then
                _G.NetManager.Send(_G.BagMessage.ReqUseItem, { count = 1, itemId = foundInstId, clientParams = {} })
            end
        end
    end)
end
_G.AutoUsePrivilegeCard = AutoUsePrivilegeCard

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG DÙNG THUỐC TĂNG EXP (12H / 1 NGÀY / 7 NGÀY / 30 PHÚT) & MỞ HỘP QUÀ MỞ SV
-- Mô tả: 
--   1. Quét mở Hộp Quà Mở SV 1 (ID 5000040) và các rương/hộp quà sự kiện mở SV.
--   2. Quét sử dụng Thuốc Tăng EXP 12 Giờ (ID 3000407) và các loại thuốc tăng EXP (3000404 -> 3000407).
--   3. Đồng thời hỗ trợ quét theo tên chứa 'Thuốc Tăng EXP' để đảm bảo không bỏ sót bất kỳ loại thuốc nào.
--   4. Gửi đồng thời qua cả 4 kênh dispatch chuẩn của game:
--      - networkRequest.ReqUseItem(count, instId, {})
--      - NetManager.Send(BagMessage.ReqUseItem, { count = count, itemId = instId, clientParams = {} })
--      - BagInfoController.UseItemReq(count, instId, {}, configId)
--      - ItemUtility.UseItem({ useCount = count, useItemId = instId, configId = configId, params = {} })
--   5. Bắn FloatingWordUtility.QuickMsg lên màn hình để User nhận biết bot đã cắn thuốc.
-- =========================================================================
local function AutoUseExpMedicine()
    pcall(function()
        if not _G.BagInfoData then return end
        local totalItems = _G.BagInfoData.TotalItems
        if not totalItems then return end

        local pMe = _G.RoleManager and _G.RoleManager.me
        local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
        if curLvl < 20 then return end

        local function DispatchUse(it, cfgId, itName)
            local instId = it.id or (it.data and it.data.id) or (it.serverInfo and it.serverInfo.id) or cfgId
            local cnt = it.count or 1
            Log(string.format(">>> [DÙNG VẬT PHẨM]: Tự động kích hoạt %s (ConfigId: %s | InstId: %s | Count: %s)! <<<", tostring(itName), tostring(cfgId), tostring(instId), tostring(cnt)), true)
            if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                _G.FloatingWordUtility.QuickMsg(string.format(">>> Đã cắn %s! <<<", tostring(itName)))
            end
            SaveOutput()

            -- Cách 1: networkRequest.ReqUseItem (Kênh chuẩn giao tiếp network của Client MU)
            pcall(function()
                if _G.networkRequest and _G.networkRequest.ReqUseItem then
                    _G.networkRequest.ReqUseItem(cnt, instId, {})
                end
            end)

            -- Cách 2: NetManager.Send BagMessage.ReqUseItem (Gói protobuf trực tiếp tới server)
            pcall(function()
                if _G.NetManager and _G.BagMessage and _G.BagMessage.ReqUseItem then
                    _G.NetManager.Send(_G.BagMessage.ReqUseItem, {
                        count = cnt,
                        itemId = instId,
                        clientParams = {}
                    })
                end
            end)

            -- Cách 3: BagInfoController.UseItemReq (Controller túi đồ của game)
            pcall(function()
                if _G.BagInfoController and _G.BagInfoController.UseItemReq then
                    _G.BagInfoController.UseItemReq(cnt, instId, {}, cfgId)
                end
            end)

            -- Cách 4: ItemUtility.UseItem (Utility mô phỏng click dùng item của UI, không truyền useParam để tránh bị redirect mở UI TipPanel)
            pcall(function()
                if _G.ItemUtility and _G.ItemUtility.UseItem then
                    _G.ItemUtility.UseItem({
                        useCount = cnt,
                        useItemId = instId,
                        configId = cfgId,
                        itemInfo = it,
                        params = {}
                    })
                end
            end)
        end

        -- Bước 1: Quét mở Hộp Quà Mở SV (ID 5000040, 5000041) nếu có
        local foundBox = false
        for _, rawItem in pairs(totalItems) do
            local item = (rawItem and rawItem.itemData) or rawItem
            if item then
                local iid = tonumber(item.itemId or (item.tblItem and item.tblItem.id) or 0)
                local iname = tostring((item.tblItem and item.tblItem.name) or "")
                if iid == 5000040 or iid == 5000041 or iid == 5000064 or iid == 5000065 or iname:find("Quà KC Sự Kiện Mở Server") or iname:find("Quà KC Sự Kiện Mở SV") then
                    DispatchUse(item, iid, iname ~= "" and iname or "Hộp Quà Mở SV")
                    foundBox = true
                end
            end
        end

        -- Nếu vừa mở hộp quà, sau 1.2s kích hoạt lại để cắn ngay thuốc EXP vừa rơi ra
        if foundBox and _G.Timer and _G.Timer.Start then
            _G.Timer.Start(1.2, function()
                if AutoUseExpMedicine then AutoUseExpMedicine() end
            end)
        end

        -- Bước 2: Dùng Thuốc Tăng EXP (3000407: 12h, 3000404 -> 3000406, hoặc tên chứa Thuốc Tăng EXP)
        for _, rawItem in pairs(totalItems) do
            local item = (rawItem and rawItem.itemData) or rawItem
            if item then
                local iid = tonumber(item.itemId or (item.tblItem and item.tblItem.id) or 0)
                local iname = tostring((item.tblItem and item.tblItem.name) or "")
                local isExpMed = false
                if iid >= 3000404 and iid <= 3000407 then
                    isExpMed = true
                elseif iname:find("Thuốc Tăng EXP") or iname:find("Thuốc EXP") then
                    isExpMed = true
                end

                if isExpMed then
                    DispatchUse(item, iid, iname ~= "" and iname or ("Thuốc Tăng EXP " .. tostring(iid)))
                    break
                end
            end
        end
    end)
end
_G.AutoUseExpMedicine = AutoUseExpMedicine

-- =========================================================================
-- [MOD FEATURE]: MUA GÓI QUÀ SỰ KIỆN MỞ SERVER (120 KC THUỐC EXP + 2 GÓI CƯỜNG HÓA MỞ SV)
-- Mô tả:
--   - Kiểm tra Server có đang trong Sự kiện Mở Server (<= 10 ngày, điều kiện 901#1&903#10).
--   - Thứ tự ưu tiên mua tại Sự Kiện Mở SV (type = 11):
--     1. Quà Thuốc Mở SV (GoodId: 110001, CountKey: 4010501, Giá: 120 KC, Hộp: 5000040) -> Lv >= 60
--     2. Quà Cường Hóa Mở SV 1 (GoodId: 110024, CountKey: 4010526, Giá: 180 KC, Hộp: 5000064) -> Lv >= 65
--     3. Quà Cường Hóa Mở SV 2 (GoodId: 110025, CountKey: 4010527, Giá: 300 KC, Hộp: 5000065) -> Lv >= 65
--     4. Quà Cường Hóa Mở SV 180 KC Mốc 2 (GoodId: 110035, CountKey: 4010536, Giá: 180 KC, Hộp: 5000064)
--   - Sau khi mua tự động nhận thư, mở hộp quà (5000040, 5000064, 5000065) và dùng ngay Thuốc EXP 12h.
-- =========================================================================
local function IsOpenServerEventActive()
    local isOpen = false
    pcall(function()
        if _G.ConditionManager and _G.ConditionManager.Check then
            if _G.ConditionManager.Check("901#1&903#10") then
                isOpen = true
            end
        end
        if not isOpen and _G.LoginData and _G.LoginData.GetOpenServerDay then
            local openDay = tonumber(_G.LoginData.GetOpenServerDay()) or 0
            if openDay >= 1 and openDay <= 10 then
                isOpen = true
            end
        end
    end)
    return isOpen
end
_G.IsOpenServerEventActive = IsOpenServerEventActive

-- =========================================================================
-- [MOD FEATURE]: LẤY SỐ LƯỢNG KIM CƯƠNG KHÓA (TUYỆT ĐỐI KHÔNG DÙNG KC KHÔNG KHÓA)
-- Mô tả: Chỉ kiểm tra và trả về số dư Kim Cương Khóa (ID 1000050 / bindDiamond),
--        tuyệt đối không cộng gộp hoặc fallback sang Kim Cương Không Khóa (1000040).
-- =========================================================================
local function GetCurrentRoleDiamonds()
    local curDiamonds = 0
    pcall(function()
        if _G.BagInfoData and _G.BagInfoData.CoinInfos and _G.BagInfoData.CoinInfos[1000050] ~= nil then
            curDiamonds = tonumber(_G.BagInfoData.CoinInfos[1000050]) or 0
        end
        if curDiamonds <= 0 and _G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId then
            curDiamonds = tonumber(_G.BagInfoData.GetItemTotalCountByItemId(1000050)) or 0
        end
        if curDiamonds <= 0 and _G.ViewData and _G.ViewData.meData and _G.ViewData.meData.GetAttribute then
            curDiamonds = tonumber(_G.EAttributeType and _G.ViewData.meData:GetAttribute(_G.EAttributeType.bindDiamond)) or 0
        end
        if curDiamonds <= 0 and _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.data then
            curDiamonds = tonumber(_G.RoleManager.me.data.diamond_bind) or 0
        end
    end)
    return curDiamonds
end
_G.GetCurrentRoleDiamonds = GetCurrentRoleDiamonds

local function IsOpenServerPackBought(countKey, prefKey)
    if prefKey and CS.UnityEngine.PlayerPrefs.GetInt(prefKey, 0) == 1 then
        return true
    end
    local bought = false
    pcall(function()
        if _G.RefreshData and _G.RefreshData.TotalRefreshTbl and _G.RefreshData.TotalRefreshTbl[countKey] then
            if (_G.RefreshData.TotalRefreshTbl[countKey].count or 0) >= 1 then
                bought = true
            end
        end
        if not bought and _G.RefreshData and _G.RefreshData.GetRefreshByKey then
            local r = _G.RefreshData.GetRefreshByKey(countKey)
            if r and (tonumber(r.count) or 0) >= 1 then
                bought = true
            end
        end
        if not bought and _G.RefreshData and _G.RefreshData.GetLimitCount then
            local lim = _G.RefreshData.GetLimitCount(countKey)
            if lim ~= nil and tonumber(lim) <= 0 then
                bought = true
            end
        end
    end)
    if bought and prefKey then
        CS.UnityEngine.PlayerPrefs.SetInt(prefKey, 1)
        CS.UnityEngine.PlayerPrefs.Save()
    end
    return bought
end
_G.IsOpenServerPackBought = IsOpenServerPackBought

-- =========================================================================
-- [MOD FEATURE]: KIỂM TRA TOGGLE BẬT/TẮT MUA GÓI KC KHÓA
-- Mô tả: Đọc trạng thái nút (mặc định BẬT) từ _G.Mod_PackToggleState / PlayerPrefs "Mod_Farm_Pack_<key>".
--        Key: OpenExp120 | OpenEnh180 | OpenEnh300 | DailyKC1 | DailyKC2
-- =========================================================================
local function IsPackToggleOn(key)
    _G.Mod_PackToggleState = _G.Mod_PackToggleState or {}
    local v = _G.Mod_PackToggleState[key]
    if v == nil then
        local saved = 1
        pcall(function() saved = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_Pack_" .. key, 1) end)
        v = (tonumber(saved) or 1) ~= 0
        _G.Mod_PackToggleState[key] = v
    end
    return v
end
_G.Mod_IsPackToggleOn = IsPackToggleOn

local function AutoBuyNewServerExpMedicinePack(onFinished)
    pcall(function()
        local pMe = _G.RoleManager and _G.RoleManager.me
        local curLvl = tonumber((pMe and pMe.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
        local targetLvl = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetLevel", 201)
        if targetLvl < 120 then targetLvl = 201 end

        if curLvl < 60 or curLvl >= targetLvl then
            if onFinished then onFinished() end
            return
        end

        -- Nếu không phải Server Mới (không có Sự kiện mở SV) -> Bỏ qua để chuyển sang mua Quà Phúc Lợi Ngày (180 -> 480 -> 180)
        if not IsOpenServerEventActive() then
            if AutoUseExpMedicine then AutoUseExpMedicine() end
            if onFinished then onFinished() end
            return
        end

        local roleId = tostring((pMe and pMe.id) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.id) or "default")
        local curDiamonds = GetCurrentRoleDiamonds()

        -- Danh sách gói ưu tiên trong Sự Kiện Mở SV:
        -- 1. Quà Thuốc 120 KC (110001)
        -- 2. Quà Cường Hóa Mở SV 1 - 180 KC (110024)
        -- 3. Quà Cường Hóa Mở SV 2 - 180 KC (110035 - nếu mở khóa) hoặc 300 KC (110025)
        local OPEN_SERVER_PACK_QUEUE = {
            {
                goodId = 110001,
                countKey = 4010501,
                cost = 120,
                minLvl = 60,
                prefKey = "Mod_BoughtOpenServerExpPack_" .. roleId,
                toggleKey = "OpenExp120",
                name = "Quà Thuốc Mở SV (120 KC - Thuốc EXP 12h)"
            },
            {
                goodId = 110024,
                countKey = 4010526,
                cost = 180,
                minLvl = 65,
                prefKey = "Mod_BoughtOpenServerEnhPack1_" .. roleId,
                toggleKey = "OpenEnh180",
                name = "Quà Cường Hóa Mở SV 1 (180 KC - 120 Chúc Phúc + 40 Linh Hồn)"
            },
            {
                goodId = 110035,
                countKey = 4010536,
                cost = 180,
                prefKey = "Mod_BoughtOpenServerEnhPack150_" .. roleId,
                toggleKey = "OpenEnh180",
                minLvl = 65,
                name = "Quà Cường Hóa Mở SV 2 (180 KC - 120 Chúc Phúc + 40 Linh Hồn)"
            },
            {
                goodId = 110025,
                countKey = 4010527,
                cost = 300,
                minLvl = 65,
                prefKey = "Mod_BoughtOpenServerEnhPack2_" .. roleId,
                toggleKey = "OpenEnh300",
                name = "Quà Cường Hóa Mở SV 2 (300 KC - 210 Chúc Phúc + 70 Linh Hồn)"
            }
        }

        local targetPack = nil
        for _, pack in ipairs(OPEN_SERVER_PACK_QUEUE) do
            -- =========================================================================
            -- [MOD FEATURE]: BỎ QUA GÓI MỞ SV ĐANG TẮT TOGGLE (KHÔNG MUA, KHÔNG GIỮ KC CHỜ)
            -- =========================================================================
            local packEnabled = (not pack.toggleKey) or IsPackToggleOn(pack.toggleKey)
            local isBought = (not packEnabled) or IsOpenServerPackBought(pack.countKey, pack.prefKey)
            if not isBought then
                if curLvl >= pack.minLvl and curDiamonds >= pack.cost then
                    targetPack = pack
                    break
                end
                -- Nếu chưa mua Gói 1 (Thuốc 120 KC) hoặc Gói 2 (Cường Hóa 180 KC) thì dừng chờ đủ KC, không nhảy cóc
                if pack.goodId == 110001 or pack.goodId == 110024 then
                    break
                end
            end
        end

        if not targetPack then
            if AutoUseExpMedicine then AutoUseExpMedicine() end
            if onFinished then onFinished() end
            return
        end

        Log(string.format(">>> [QUÀ MỞ SV]: Cấp %d (Đủ %d KC) -> Tự động mua %s (GoodId: %d | Giá: %d KC)! <<<",
            curLvl, curDiamonds, targetPack.name, targetPack.goodId, targetPack.cost), true)
        if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
            _G.FloatingWordUtility.QuickMsg(string.format(">>> Mua %s! <<<", targetPack.name))
        end
        SaveOutput()

        -- Gửi truy vấn mở tab Sự kiện mở SV để server đồng bộ
        pcall(function()
            if _G.NetManager and _G.CommerceMessage and _G.CommerceMessage.ReqGetCommercialActivityInfo then
                _G.NetManager.Send(_G.CommerceMessage.ReqGetCommercialActivityInfo, {
                    icon = (_G.CommercializeActivityTab and _G.CommercializeActivityTab.Opening_service) or 1,
                    groupId = 100
                })
            end
        end)

        -- Gửi gói tin mua gói quà
        pcall(function()
            if _G.networkRequest and _G.networkRequest.ReqBuy then
                _G.networkRequest.ReqBuy(targetPack.goodId, 1)
            elseif _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, {
                    goodId = targetPack.goodId,
                    buyCount = 1
                })
            end
        end)

        CS.UnityEngine.PlayerPrefs.SetInt(targetPack.prefKey, 1)
        CS.UnityEngine.PlayerPrefs.Save()

        -- Sau khi mua: Kiểm tra túi đồ & hòm thư qua nhiều nhịp (1.5s, 3.0s, 4.5s) để nhận thư, mở hộp và mua tiếp gói kế tiếp nếu còn KC
        Timer.Start(1.5, function()
            pcall(function()
                if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailList then
                    _G.NetManager.Send(_G.MailMessage.ReqGetMailList, {})
                end
                if _G.networkRequest and _G.networkRequest.ReqBagInfo then
                    _G.networkRequest.ReqBagInfo()
                end
            end)
            if AutoUseExpMedicine then AutoUseExpMedicine() end

            Timer.Start(1.5, function()
                pcall(function()
                    Log(string.format(">>> [HÒM THƯ]: Tự động nhận %s từ thư vào túi đồ! <<<", targetPack.name), true)
                    SaveOutput()
                    if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailItems then
                        _G.NetManager.Send(_G.MailMessage.ReqGetMailItems)
                    end
                end)
                if AutoUseExpMedicine then AutoUseExpMedicine() end

                Timer.Start(1.5, function()
                    if AutoUseExpMedicine then AutoUseExpMedicine() end
                    -- Gọi đệ quy kiểm tra xem còn đủ KC mua gói Mở SV tiếp theo trong hàng đợi không
                    AutoBuyNewServerExpMedicinePack(onFinished)
                end)
            end)
        end)
    end)
end
_G.AutoBuyNewServerExpMedicinePack = AutoBuyNewServerExpMedicinePack


-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG NHẬN PHÚC LỢI CỘNG ĐỒNG TOÀN DIỆN & HÒM THƯ (LV 30, 60, 100)
-- Mô tả: Kiểm tra và nhận toàn bộ các mốc Phúc Lợi Cộng Đồng theo điều kiện cấp độ nhân vật:
--        - Mốc 1 (Lv 30): Hướng Dẫn Game (Gift 2200008, CountKey 2444009) -> 250 KC + 250K Vàng
--        - Mốc 2 (Lv 30): Liên Kết SĐT (Gift 2200005, CountKey 2444006) -> Rương Quà
--        - Mốc 3 (Lv 100): Theo Dõi FB (Gift 2200006, CountKey 2444007) -> 250 KC + 250K Vàng
--        - Mốc 4 (Lv 100): Tham Gia Nhóm (Gift 2200007, CountKey 2444008) -> Rương Quà
--        Kiểm tra trực tiếp RechargeData.GetCount(countKey) == 0 để nhận từng mốc,
--        cho phép quét lại toàn bộ tại Level 60 và 100 để không bao giờ bị bỏ sót!
-- =========================================================================
local COMMUNITY_WELFARE_MILESTONES = {
    { id = 2200008, countKey = 2444009, minLvl = 30, name = "Hướng Dẫn Game (250 KC + 250K Vàng)" },
    { id = 2200005, countKey = 2444006, minLvl = 30, name = "Liên Kết SĐT" },
    { id = 2200006, countKey = 2444007, minLvl = 100, name = "Theo Dõi FB (250 KC + 250K Vàng)" },
    { id = 2200007, countKey = 2444008, minLvl = 100, name = "Tham Gia Nhóm (Rương Quà)" },
}

local function AutoClaimCommunityWelfareAndMail(onFinished)
    pcall(function()
        local pMe = _G.RoleManager and _G.RoleManager.me
        local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)

        if curLvl < 30 then
            if onFinished then onFinished() end
            return
        end

        local claimedAny = false
        for _, m in ipairs(COMMUNITY_WELFARE_MILESTONES) do
            if curLvl >= m.minLvl then
                local cCount = (_G.RechargeData and _G.RechargeData.GetCount and _G.RechargeData.GetCount(m.countKey)) or 0
                if cCount == 0 then
                    Log(string.format(">>> [CỘNG ĐỒNG]: Cấp %d đạt mốc -> Tự động nhận Phúc Lợi: %s (GiftId: %d)! <<<", curLvl, m.name, m.id), true)
                    SaveOutput()
                    if _G.networkRequest and _G.networkRequest.ReqGetGift then
                        _G.networkRequest.ReqGetGift({ m.id })
                    elseif _G.NetManager and _G.RechargeMessage and _G.RechargeMessage.ReqGetGift then
                        _G.NetManager.Send(_G.RechargeMessage.ReqGetGift, { id = { m.id } })
                    end
                    claimedAny = true
                end
            end
        end

        -- Sau 1.5s: Tự động đồng bộ hòm thư và nhận tất cả quà đính kèm
        Timer.Start(1.5, function()
            pcall(function()
                if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailList then
                    _G.NetManager.Send(_G.MailMessage.ReqGetMailList, {})
                end
            end)
            Timer.Start(1.5, function()
                pcall(function()
                    if claimedAny then
                        Log(">>> [HÒM THƯ]: Tự động nhận tất cả quà từ thư vào túi đồ (ReqGetMailItems)! <<<", true)
                        SaveOutput()
                    end
                    if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailItems then
                        _G.NetManager.Send(_G.MailMessage.ReqGetMailItems)
                    end
                end)
                Timer.Start(1.5, function()
                    local proceedWithShopAndDiamondPacks = function()
                        if AutoBuyDailyBlessStonesFromShop then
                            AutoBuyDailyBlessStonesFromShop(function()
                                if AutoBuyDailyDiamondGiftPacks then
                                    AutoBuyDailyDiamondGiftPacks(onFinished)
                                elseif onFinished then
                                    onFinished()
                                end
                            end)
                        elseif AutoBuyDailyDiamondGiftPacks then
                            AutoBuyDailyDiamondGiftPacks(onFinished)
                        elseif onFinished then
                            onFinished()
                        end
                    end

                    if AutoBuyNewServerExpMedicinePack then
                        AutoBuyNewServerExpMedicinePack(proceedWithShopAndDiamondPacks)
                    else
                        proceedWithShopAndDiamondPacks()
                    end
                end)
            end)
        end)
    end)
end
_G.AutoClaimCommunityWelfareAndMail = AutoClaimCommunityWelfareAndMail

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG MUA 100 ĐÁ CHÚC PHÚC SHOP VÀNG (DAILY BLESS BUY)
-- Mô tả: Mua tối đa 100 viên Đá Chúc Phúc trong Shop Vàng (GoodId: 20101 | 500 Vàng/viên = 50.000 Vàng/ngày)
--        để phục vụ cường hóa trang bị lên cao trong chu trình 30s upgrade.
-- =========================================================================
local function AutoBuyDailyBlessStonesFromShop(onFinished)
    pcall(function()
        local pMe = _G.RoleManager and _G.RoleManager.me
        local roleId = tostring((pMe and pMe.id) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.id) or "default")
        local todayStr = os.date("%Y%m%d")
        local prefKey = "Mod_ShopBless_Date_" .. roleId
        local savedDate = CS.UnityEngine.PlayerPrefs.GetString(prefKey, "")

        -- Kiểm tra số lần còn lại trong ngày (CountKey 2360001)
        local remainCount = 100
        pcall(function()
            if _G.RefreshData and _G.RefreshData.GetLimitCount then
                local rem = _G.RefreshData.GetLimitCount(2360001)
                if rem ~= nil and tonumber(rem) ~= nil then
                    remainCount = tonumber(rem)
                end
            end
        end)

        if savedDate == todayStr and remainCount <= 0 then
            if onFinished then onFinished() end
            return
        end

        -- Kiểm tra số Vàng hiện có (Vàng Khoá 1000021 hoặc Vàng Thường 1000011 / 1001)
        local curGold = 0
        pcall(function()
            if _G.BagInfoData and _G.BagInfoData.GetItemTotalCountByItemId then
                curGold = _G.BagInfoData.GetItemTotalCountByItemId(1000021) or 0
                if curGold <= 0 then
                    curGold = _G.BagInfoData.GetItemTotalCountByItemId(1000011) or _G.BagInfoData.GetItemTotalCountByItemId(1001) or 0
                end
            end
            if curGold <= 0 and _G.ViewData and _G.ViewData.meData and _G.ViewData.meData.GetAttribute then
                curGold = (_G.EAttributeType and _G.ViewData.meData:GetAttribute(_G.EAttributeType.bindGold)) or 0
                if curGold <= 0 then
                    curGold = (_G.EAttributeType and _G.ViewData.meData:GetAttribute(_G.EAttributeType.gold)) or 0
                end
            end
            if curGold <= 0 and _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.data then
                curGold = _G.RoleManager.me.data.bindGold or _G.RoleManager.me.data.gold or 0
            end
        end)

        -- Cần tối thiểu 500 Vàng để mua ít nhất 1 viên
        local buyNum = math.min(remainCount, math.floor(curGold / 500))
        if buyNum > 100 then buyNum = 100 end

        if buyNum <= 0 then
            if onFinished then onFinished() end
            return
        end

        Log(string.format(">>> [SHOP VÀNG]: Tự động mua %d viên Đá Chúc Phúc (GoodId: 20101 | Chi phí: %d Vàng)... <<<", buyNum, buyNum * 500), true)
        SaveOutput()

        -- Gửi gói tin mua trực tiếp qua NetManager / networkRequest
        pcall(function()
            if _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, {
                    goodId = 20101,
                    buyCount = buyNum
                })
            elseif _G.networkRequest and _G.networkRequest.ReqBuy then
                _G.networkRequest.ReqBuy(20101, buyNum)
            end
        end)

        CS.UnityEngine.PlayerPrefs.SetString(prefKey, todayStr)
        CS.UnityEngine.PlayerPrefs.Save()

        Timer.Start(1.0, function()
            Log(string.format(">>> [SHOP VÀNG]: Đã mua thành công %d viên Đá Chúc Phúc vào túi đồ! <<<", buyNum), true)
            SaveOutput()
            if onFinished then onFinished() end
        end)
    end)
end
_G.AutoBuyDailyBlessStonesFromShop = AutoBuyDailyBlessStonesFromShop

-- =========================================================================
-- [MOD FEATURE]: MUA QUÀ PHÚC LỢI KIM CƯƠNG NGÀY THEO CHIẾN LƯỢC SERVER MỚI / SERVER CŨ
-- Mô tả:
--   1. Nếu là SERVER MỚI (Có Sự kiện Mở SV):
--      - Phải mua xong Quà Thuốc 120 KC (110001) + 2 Gói Cường Hóa 180 KC Mở SV (110024, 110035) trước.
--      - Sau đó nếu còn KC (>= 180 KC) sẽ mua tiếp tối đa 2 gói 180 KC ở Quà Phúc Lợi Ngày.
--   2. Nếu là SERVER CŨ (Không có Sự kiện Mở SV):
--      - Mua theo đúng thứ tự: Gói 180 KC (Lần 1) -> Gói 480 KC (Lần 1) -> Gói 180 KC (Lần 2).
-- =========================================================================
AutoBuyDailyDiamondGiftPacks = function(onFinished)
    pcall(function()
        local pMe = _G.RoleManager and _G.RoleManager.me
        local curLvl = tonumber((pMe and pMe.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
        local targetLvl = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetLevel", 201)
        if targetLvl < 120 then targetLvl = 201 end

        if curLvl < 65 or curLvl >= targetLvl then
            if onFinished then onFinished() end
            return
        end

        local roleId = tostring((pMe and pMe.id) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.id) or "default")
        -- =========================================================================
        -- [MOD FEATURE]: BỘ ĐẾM GÓI PHÚC LỢI NGÀY LƯU THEO NGÀY (TỰ RESET MỖI NGÀY)
        -- Mô tả: Key PlayerPrefs gắn thêm hậu tố ngày (YYYYMMDD) -> sang ngày mới bộ đếm tự về 0.
        -- =========================================================================
        local todayStr = os.date("%Y%m%d")
        local buy180Key = "Mod_Bought180PackCount_" .. roleId .. "_" .. todayStr
        local buy480Key = "Mod_Bought480PackCount_" .. roleId .. "_" .. todayStr
        local kc1On = IsPackToggleOn("DailyKC1")
        local kc2On = IsPackToggleOn("DailyKC2")
        if not kc1On and not kc2On then
            if onFinished then onFinished() end
            return
        end
        local bought180Count = CS.UnityEngine.PlayerPrefs.GetInt(buy180Key, 0)
        local bought480Count = CS.UnityEngine.PlayerPrefs.GetInt(buy480Key, 0)

        local isNewSv = IsOpenServerEventActive and IsOpenServerEventActive() or false

        -- Lấy Config ID và CountKey của Quà KC I (180 KC) và Quà KC II (480 KC)
        local packKC1_Id = 220228
        local packKC1_CountKey = 4010305
        local packKC2_Id = 220244
        local packKC2_CountKey = 4010316

        pcall(function()
            if _G.RechargeData and _G.RechargeData.GetNewBuyPrizeInfor then
                local prizeItemData = _G.RechargeData.GetNewBuyPrizeInfor()
                if prizeItemData and #prizeItemData > 0 then
                    for _, v in ipairs(prizeItemData) do
                        local costArray = string.split(v.cost or "", "#")
                        local costVal = tonumber(costArray[2]) or 0
                        if costVal == 180 then
                            packKC1_Id = v.id or packKC1_Id
                            packKC1_CountKey = v.countKey or packKC1_CountKey
                        elseif costVal == 480 then
                            packKC2_Id = v.id or packKC2_Id
                            packKC2_CountKey = v.countKey or packKC2_CountKey
                        end
                    end
                end
            end
        end)

        local remainKC1 = 2 - bought180Count
        local remainKC2 = 1 - bought480Count
        pcall(function()
            if _G.RechargeData and _G.RechargeData.GetBuyPrizeLimitCountData then
                local r1 = _G.RechargeData.GetBuyPrizeLimitCountData(packKC1_CountKey)
                if r1 ~= nil then remainKC1 = tonumber(r1) or 0 end
                local r2 = _G.RechargeData.GetBuyPrizeLimitCountData(packKC2_CountKey)
                if r2 ~= nil then remainKC2 = tonumber(r2) or 0 end
            end
        end)

        local curDiamonds = GetCurrentRoleDiamonds and GetCurrentRoleDiamonds() or 0
        if curDiamonds < 180 then
            if onFinished then onFinished() end
            return
        end

        if isNewSv then
            -- [NHÁNH SERVER MỚI]:
            -- Phải hoàn tất mua Quà Thuốc 120 KC (4010501) + 2 Gói Cường Hóa Mở SV (4010526 & 4010536) trước!
            -- =========================================================================
            -- [MOD FEATURE]: GÓI MỞ SV ĐANG TẮT TOGGLE COI NHƯ ĐÃ XONG (KHÔNG GIỮ KC CHỜ)
            -- =========================================================================
            local enh180On = IsPackToggleOn("OpenEnh180")
            local enh300On = IsPackToggleOn("OpenEnh300")
            local boughtExp = (not IsPackToggleOn("OpenExp120")) or IsOpenServerPackBought(4010501, "Mod_BoughtOpenServerExpPack_" .. roleId)
            local boughtEnh1 = (not enh180On) or IsOpenServerPackBought(4010526, "Mod_BoughtOpenServerEnhPack1_" .. roleId)
            local boughtEnh2 = ((not enh180On) and (not enh300On))
                            or (enh180On and IsOpenServerPackBought(4010536, "Mod_BoughtOpenServerEnhPack150_" .. roleId))
                            or (enh300On and IsOpenServerPackBought(4010527, "Mod_BoughtOpenServerEnhPack2_" .. roleId))

            if not (boughtExp and boughtEnh1 and boughtEnh2) then
                -- Giữ KC để mua các gói bên Sự Kiện Mở SV trước!
                if onFinished then onFinished() end
                return
            end

            -- Đã mua xong các gói bên Sự Kiện Mở SV -> Nếu còn KC thì mua tiếp tối đa 2 gói 180 KC ở Quà Phúc Lợi Ngày
            if kc1On and bought180Count < 2 and remainKC1 > 0 and curDiamonds >= 180 then
                local nextCount = bought180Count + 1
                Log(string.format(">>> [QUÀ PHÚC LỢI NGÀY - SV MỚI]: Cấp %d (Còn %d KC) -> Mua tiếp QUÀ KC I lần %d/2 (GoodId: %d | 180 KC)! <<<",
                    curLvl, curDiamonds, nextCount, packKC1_Id), true)
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg(string.format(">>> Mua Quà KC I 180 KC (Lần %d/2)! <<<", nextCount))
                end
                SaveOutput()

                if _G.networkRequest and _G.networkRequest.ReqBuy then
                    _G.networkRequest.ReqBuy(packKC1_Id, 1)
                elseif _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                    _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, { goodId = packKC1_Id, buyCount = 1 })
                end

                CS.UnityEngine.PlayerPrefs.SetInt(buy180Key, nextCount)
                CS.UnityEngine.PlayerPrefs.Save()

                if curDiamonds - 180 >= 180 and nextCount < 2 then
                    Timer.Start(1.2, function()
                        AutoBuyDailyDiamondGiftPacks(onFinished)
                    end)
                    return
                end
            end
        else
            -- [NHÁNH SERVER CŨ (KHÔNG CÓ SỰ KIỆN MỞ SV)]:
            -- Mua theo đúng thứ tự: 180 KC (Lần 1) -> 480 KC (Lần 1) -> 180 KC (Lần 2)
            -- =========================================================================
            -- [MOD FEATURE]: BỎ QUA BƯỚC CỦA GÓI ĐANG TẮT TOGGLE (KHÔNG KẸT CHỜ)
            -- Mô tả: Tắt KC I -> chỉ mua 480. Tắt KC II -> mua 180 rồi 180 lần 2 luôn.
            -- =========================================================================
            local step1Done = (not kc1On) or bought180Count >= 1 or remainKC1 <= 0
            local step2Done = (not kc2On) or bought480Count >= 1 or remainKC2 <= 0
            if kc1On and bought180Count == 0 and remainKC1 > 0 and curDiamonds >= 180 then
                -- Bước 1: Mua Gói 180 KC (Lần 1)
                local nextCount = 1
                Log(string.format(">>> [QUÀ PHÚC LỢI NGÀY - SV CŨ]: Cấp %d (Có %d KC) -> Bước 1: Mua QUÀ KC I lần 1 (GoodId: %d | 180 KC)! <<<",
                    curLvl, curDiamonds, packKC1_Id), true)
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg(">>> [1/3] Mua Quà KC I 180 KC (Lần 1)! <<<")
                end
                SaveOutput()

                if _G.networkRequest and _G.networkRequest.ReqBuy then
                    _G.networkRequest.ReqBuy(packKC1_Id, 1)
                elseif _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                    _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, { goodId = packKC1_Id, buyCount = 1 })
                end

                CS.UnityEngine.PlayerPrefs.SetInt(buy180Key, nextCount)
                CS.UnityEngine.PlayerPrefs.Save()

                if curDiamonds - 180 >= (kc2On and 480 or 180) then
                    Timer.Start(1.2, function()
                        AutoBuyDailyDiamondGiftPacks(onFinished)
                    end)
                    return
                end
            elseif kc2On and step1Done and bought480Count == 0 and remainKC2 > 0 then
                -- Bước 2: Mua Gói 480 KC (Lần 1) khi đủ >= 480 KC
                if curDiamonds >= 480 then
                    local next480 = 1
                    Log(string.format(">>> [QUÀ PHÚC LỢI NGÀY - SV CŨ]: Cấp %d (Có %d KC) -> Bước 2: Mua QUÀ KC II (GoodId: %d | 480 KC)! <<<",
                        curLvl, curDiamonds, packKC2_Id), true)
                    if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                        _G.FloatingWordUtility.QuickMsg(">>> [2/3] Mua Quà KC II 480 KC! <<<")
                    end
                    SaveOutput()

                    if _G.networkRequest and _G.networkRequest.ReqBuy then
                        _G.networkRequest.ReqBuy(packKC2_Id, 1)
                    elseif _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                        _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, { goodId = packKC2_Id, buyCount = 1 })
                    end

                    CS.UnityEngine.PlayerPrefs.SetInt(buy480Key, next480)
                    CS.UnityEngine.PlayerPrefs.Save()

                    if kc1On and curDiamonds - 480 >= 180 then
                        Timer.Start(1.2, function()
                            AutoBuyDailyDiamondGiftPacks(onFinished)
                        end)
                        return
                    end
                end
            elseif kc1On and bought180Count == 1 and step2Done and remainKC1 > 0 and curDiamonds >= 180 then
                -- Bước 3: Mua Gói 180 KC (Lần 2)
                local nextCount = 2
                Log(string.format(">>> [QUÀ PHÚC LỢI NGÀY - SV CŨ]: Cấp %d (Có %d KC) -> Bước 3: Mua QUÀ KC I lần 2 (GoodId: %d | 180 KC)! <<<",
                    curLvl, curDiamonds, packKC1_Id), true)
                if _G.FloatingWordUtility and _G.FloatingWordUtility.QuickMsg then
                    _G.FloatingWordUtility.QuickMsg(">>> [3/3] Mua Quà KC I 180 KC (Lần 2)! <<<")
                end
                SaveOutput()

                if _G.networkRequest and _G.networkRequest.ReqBuy then
                    _G.networkRequest.ReqBuy(packKC1_Id, 1)
                elseif _G.NetManager and _G.ItemBuyMessage and _G.ItemBuyMessage.ReqBuy then
                    _G.NetManager.Send(_G.ItemBuyMessage.ReqBuy, { goodId = packKC1_Id, buyCount = 1 })
                end

                CS.UnityEngine.PlayerPrefs.SetInt(buy180Key, nextCount)
                CS.UnityEngine.PlayerPrefs.Save()
            end
        end

        if onFinished then onFinished() end
    end)
end
_G.AutoBuyDailyDiamondGiftPacks = AutoBuyDailyDiamondGiftPacks

-- =========================================================================
-- [MOD FEATURE]: VÒNG LẶP NÂNG CẤP TỔNG HỢP ĐỊNH KỲ 30S (XUYÊN SUỐT TOÀN DIỆN)
-- Mô tả: Chạy độc lập và xuyên suốt vòng đời bot (làm tân thủ hay đã tốt nghiệp treo bãi train):
--        1. Tự động kiểm tra mua Máu (HP) & Mana (MP) nếu dưới 100 -> Mua bù lên 500 (AutoBuyPotionsIfLow)
--        2. Tự động phân bổ điểm tiềm năng (AutoAddAttributePoints)
--        3. Tự động mặc trang bị xịn hơn & Auto Chuyển Trang Bị (AutoEquipBetterItems)
--        4. Tự động thu hồi trang bị rác làm sạch túi (AutoRecycleBagItems qua BlackSmith - không cần VIP)
--        5. Tự động nhận thưởng nhiệm vụ nhánh / thưởng (SolveBranchAndRewardsTasks)
--        6. Tự động Cường Hóa Đều trang bị (+15) (AutoEvenEnhanceEquipments)
--        7. Tự động Nâng Cấp Đều Huỳnh Thạch (+15) (AutoEvenUpgradeGems)
--        8. Tự động dọn dẹp các popup, UI che màn hình (DismissBlockers & Hide Bag UIs)
-- =========================================================================
_G.Global30sUpgradeTimer = _G.Global30sUpgradeTimer or nil

RunPeriodicUpgradeCycle = function()
    if not _G.Bot_Running or _G.Bot_PauseTask then return end
    if _G.Bot_PauseTask then return end

    local pMe = _G.RoleManager and _G.RoleManager.me
    local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
    if curLvl < 20 then return end

    pcall(function()
        Log("[Chu Kỳ Nâng Cấp 30s]: Kiểm tra Máu/Mana, Điểm, Mặc đồ & Cường hóa", true)

        -- 0.01. Tự động nhận thư và quà đính kèm định kỳ mỗi 30s (luôn chạy kể cả Farm KC)
        pcall(function()
            if _G.NetManager and _G.MailMessage then
                if _G.MailMessage.ReqGetMailList then _G.NetManager.Send(_G.MailMessage.ReqGetMailList, {}) end
                if _G.MailMessage.ReqGetMailItems then _G.NetManager.Send(_G.MailMessage.ReqGetMailItems) end
            end
            if _G.MailController and _G.MailController.ReqGetMailItems then
                _G.MailController.ReqGetMailItems()
            end
        end)

        -- 0.02. Tự động kiểm tra mua 100 Đá Chúc Phúc Shop Vàng
        if AutoBuyDailyBlessStonesFromShop then
            AutoBuyDailyBlessStonesFromShop()
        end

        -- 0.025. Tự động kiểm tra mua Gói Quà Kim Cương Ngày (Chỉ mua khi KHÔNG ở chế độ Farm KC)
        if AutoBuyDailyDiamondGiftPacks then
            AutoBuyDailyDiamondGiftPacks()
        end

        -- 0. Tự động mua bù Máu & Mana nếu < 100 -> Mua bù lên 200 bình (theo yêu cầu USER)
        if AutoBuyPotionsIfLow then
            AutoBuyPotionsIfLow(50, 200)
        end

        -- 0.05. Tự động dùng Thẻ Đặc Quyền (120 Phút) nếu có trong túi
        if AutoUsePrivilegeCard then
            AutoUsePrivilegeCard()
        end

        -- 0.06. Tự động dùng Thuốc Tăng EXP 12 Giờ (ID 3000407) & Mở Hộp Quà Mở SV (ID 5000040)
        if AutoUseExpMedicine then
            AutoUseExpMedicine()
        end

        -- 0.07. Tự động mua Quà Thuốc Mở SV (Chỉ mua khi KHÔNG ở chế độ Farm KC)
        if AutoBuyNewServerExpMedicinePack then
            AutoBuyNewServerExpMedicinePack()
        end

        -- 0.1. Tự động nhận thưởng Sự kiện mở SV & Phúc lợi
        if AutoClaimNewServerRewards then
            AutoClaimNewServerRewards()
        end

        -- 0.2. Tự động nhận quà Phúc Lợi Ngày / Cộng đồng (mỗi ngày 1 lần)
        if AutoClaimDailyWelfare then
            AutoClaimDailyWelfare()
        end

        -- 0.3. Tự động nhận quà Phúc Lợi Cộng Đồng (Hướng Dẫn Game 250 KC) & Nhận Thư
        if AutoClaimCommunityWelfareAndMail then
            AutoClaimCommunityWelfareAndMail()
        end

        -- 1. Phân bổ điểm tiềm năng
        if AutoAddAttributePoints then
            AutoAddAttributePoints()
        end

        -- 2. Tự động mặc trang bị xịn hơn & Chuyển cường hóa
        if AutoEquipBetterItems then
            AutoEquipBetterItems()
        elseif _G.RoleEquipUtility and _G.RoleEquipUtility.AutoWearAll then
            _G.RoleEquipUtility.AutoWearAll()
        end
        DismissBlockers()

        -- 3. [QUY TẮC BẮT BUỘC]: CHỜ 5 GIÂY CHO SERVER ĐỒNG BỘ CHUYỂN CƯỜNG HÓA RỒI MỚI THU HỒI RÁC
        Timer.Start(5.0, function()
            pcall(function()
                DismissBlockers()

                -- Thu hồi trang bị rác sau khi đã mặc đồ xịn và kế thừa xong (Chỉ kích hoạt khi Lv >= 50)
                local pMe = _G.RoleManager and _G.RoleManager.me
                local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
                if curLvl >= 50 and AutoRecycleBagItems then
                    AutoRecycleBagItems()
                end

                -- Quét nhận thưởng nhiệm vụ nhánh / thưởng
                if SolveBranchAndRewardsTasks then
                    SolveBranchAndRewardsTasks()
                end

                -- Cường hóa đều trang bị (mục tiêu mốc +30 hoặc tối đa theo nguyên liệu)
                if not _G.AutoEvenEnhanceRunning and AutoEvenEnhanceEquipments then
                    AutoEvenEnhanceEquipments(30)
                end

                -- Nâng cấp đều Huỳnh Thạch (mục tiêu mốc +30, chạy khi Lv >= 60)
                Timer.Start(2.0, function()
                    local pMe = _G.RoleManager and _G.RoleManager.me
                    local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
                    if curLvl >= 60 and not _G.AutoEvenUpgradeGemsRunning and AutoEvenUpgradeGems then
                        AutoEvenUpgradeGems(30)
                    end
                end)

                DismissBlockers()
            end)
        end)
    end)
end
_G.RunPeriodicUpgradeCycle = RunPeriodicUpgradeCycle

StartGlobal30sUpgradePipeline = function()
    if _G.Global30sUpgradeTimer then
        pcall(function() Timer.Stop(_G.Global30sUpgradeTimer) end)
        _G.Global30sUpgradeTimer = nil
    end

    _G.Global30sUpgradeTimer = Timer.StartLoop(30.0, -1, function()
        if not _G.Bot_Running or _G.Bot_PauseTask then return end
        if _G.Bot_PauseTask then return end
        _G.RunPeriodicUpgradeCycle()
    end)
    Log("-> [GLOBAL 30s UPGRADE]: Đã kích hoạt chu trình nâng cấp định kỳ 30s xuyên suốt toàn diện!", true)
    SaveOutput()

    -- Thực thi ngay lập tức 1 chu kỳ đầu tiên không cần chờ 30 giây
    _G.RunPeriodicUpgradeCycle()
end
_G.StartGlobal30sUpgradePipeline = StartGlobal30sUpgradePipeline

-- =========================================================================
-- [MOD FEATURE]: TỰ ĐỘNG FARM KIM CƯƠNG (BOSS PHÚC LỢI TẦNG 1 - LV >= 200)
-- Mô tả: Tự động vào Room Boss Phúc Lợi Tầng 1 (2101000), phát hiện Nữ Hoàng
--        Băng Giá Lv80 (210100100), auto đánh, đếm số boss tiêu diệt,
--        nhặt đồ rơi, lặp lại liên tục; nếu room trống thì đổi room ngay.
-- =========================================================================
_G.Mod_FarmKCActive = _G.Mod_FarmKCActive or false
_G.Mod_FarmKCCount = _G.Mod_FarmKCCount or 0
_G.Mod_FarmKCRunning = false
_G.Mod_FarmKCTimer = nil

-- =========================================================================
-- [MOD FEATURE]: VÀO ROOM BOSS PHÚC LỢI TẦNG 1 & VỀ LORENCIA (FARM KC TỐI ƯU)
-- Mô tả: Tự động về Lorencia (1001: 141#123) chỉ dùng ReqCallFlag (bỏ ReqTransmit),
--        Jiggle 1-2 nhịp +-1 ô chống lag, dãn thời gian nghỉ 10s trước khi vào room mới,
--        sau khi diệt boss chờ 5s nhặt đồ, quét quái trong secret room tần suất 3s/lần.
-- =========================================================================
local function JiggleLorencia(targetX, targetY)
    pcall(function()
        if PathFinderManager and PathFinderManager.MoveToPos then
            PathFinderManager.MoveToPos(1001, Vector2(targetX, targetY))
        elseif networkRequest and networkRequest.ReqMove then
            local sTime = (Time and Time.GetServerTime and Time.GetServerTime()) or 0
            networkRequest.ReqMove(targetX, targetY, 1, sTime, 0)
        end
        if RoleManager and RoleManager.me and RoleManager.me.base and RoleManager.me.base.LineMoveTo then
            RoleManager.me.base:LineMoveTo(Vector2(targetX, targetY), 1)
        end
    end)
end

local function ReturnToLorencia()
    if _G.Mod_FarmKCActive and _G.ExitQueenAndGoFarmSpot then return _G.ExitQueenAndGoFarmSpot() end; Log("[Farm KC] Thoát phó bản & CallFlag về Lorencia (141#123)...", true)
    SaveOutput()

    -- 1. Thoát phó bản cũ
    pcall(function()
        if TranScriptData and TranScriptData.InTranscript then
            if TranScriptController and TranScriptController.ReqExitInstance then
                TranScriptController.ReqExitInstance()
            elseif networkRequest and networkRequest.ReqExitInstance then
                networkRequest.ReqExitInstance()
            end
        end
    end)

    -- 2. CallFlag về Lorencia 141#123 (CHỈ DÙNG ReqCallFlag, KHÔNG dùng ReqTransmit)
    local lineId = (_G.SceneData and _G.SceneData.line) or 1
    pcall(function()
        if _G.networkRequest and _G.networkRequest.ReqCallFlag then
            _G.networkRequest.ReqCallFlag(1, 0, 1001, lineId, 141, 123, 0)
        elseif _G.NetManager and _G.MapMessage and _G.MapMessage.ReqCallFlag then
            _G.NetManager.Send(_G.MapMessage.ReqCallFlag, {
                type = 1,
                rid = 0,
                mapId = 1001,
                line = lineId,
                x = 141,
                y = 123,
                hostId = 0
            })
        end
    end)
end

local function DoEnterSecretRoom(callback)
    if not _G.Bot_Running or _G.Bot_PauseTask then return end
    if DismissBlockers then DismissBlockers() end

    Log("[Farm KC] Kích hoạt vào Room Boss Phúc Lợi Tầng 1...", false)
    pcall(function()
        if networkRequest then
            if networkRequest.ReqGetBossMapAndCount then networkRequest.ReqGetBossMapAndCount() end
            if networkRequest.ReqInstanceCoolDown then networkRequest.ReqInstanceCoolDown(1106) end
            if networkRequest.ReqBossStateByType and MonsterBossType then
                networkRequest.ReqBossStateByType(MonsterBossType.secretBoss)
            end
        end
    end)

    pcall(function()
        if UIManager and UIID and UIID.Instance_BossUI then
            UIManager.Show(UIID.Instance_BossUI, { openFirstTab = 7, Monsterid = 210100100 })
        end
    end)

    local timerObj = _G.Timer or Timer
    if timerObj and timerObj.Start then
        timerObj.Start(0.6, function()
            if not _G.Bot_Running or _G.Bot_PauseTask then return end
            pcall(function()
                local bossUI = UIManager and UIManager.GetUiByName and ((UIID and UIID.Instance_BossUI and UIManager.GetUiByName(UIID.Instance_BossUI)) or UIManager.GetUiByName("Instance_BossUI"))
                local secretTemp = bossUI and bossUI.secretBossTemplate

                if secretTemp and secretTemp.EnterSecret then
                    secretTemp:EnterSecret(210100001, { "31", "222" })
                else
                    if PathFinderManager and PathFinderManager.FlyTransferScene then
                        PathFinderManager.FlyTransferScene(210100001)
                    end
                end

                if UIManager and UIID and UIID.Instance_BossUI then
                    UIManager.Hide(UIID.Instance_BossUI)
                end
            end)

            if callback then
                timerObj.Start(2.5, function() if _G.Bot_Running and not _G.Bot_PauseTask then callback() end end)
            end
        end)
    else
        pcall(function()
            if PathFinderManager and PathFinderManager.FlyTransferScene then
                PathFinderManager.FlyTransferScene(210100001)
            end
        end)
        if callback then callback() end
    end
end
_G.DoEnterSecretRoom = DoEnterSecretRoom

local function FindBossNuHoangBangGia()
    if RoleManager and RoleManager.GetMonsterRoleByConfigId then
        local list = RoleManager.GetMonsterRoleByConfigId({ 210100100, 210100101 })
        if list and #list > 0 then
            for _, m in ipairs(list) do
                if m and m.hp and m.hp > 0 then
                    return m
                end
            end
        end
    end

    if RoleManager and RoleManager.GetRolesByType and ERoleType and ERoleType.Monster then
        local mTable = RoleManager.GetRolesByType(ERoleType.Monster)
        if mTable then
            for _, m in pairs(mTable) do
                if m and m.hp and m.hp > 0 then
                    local cfgId = (m.GetConfigId and m:GetConfigId()) or (m.data and (m.data.monsterId or m.data.configId))
                    local mName = tostring(m.name or (m.data and m.data.name) or "")
                    if cfgId == 210100100 or cfgId == 210100101 or string.find(mName, "Nữ Hoàng") or string.find(mName, "Băng Giá") or string.find(mName, "Nu Hoang") then
                        return m
                    end
                end
            end
        end
    end

    return nil
end
_G.FindBossNuHoangBangGia = FindBossNuHoangBangGia

local farmKcState = "INIT"
local farmKcStateTime = 0
local activeFarmBoss = nil
local lastBossCheckTime = 0

local function FarmKCStepLoop()
    if not _G.Bot_Running or _G.Bot_PauseTask or not _G.Mod_FarmKCActive then
        if _G.StopFarmKCRoutine then _G.StopFarmKCRoutine() end
        return
    end

    if not _G.Bot_Running or _G.Bot_PauseTask then return end
    if DismissBlockers then DismissBlockers() end

    -- [BƯỚC 6]: DỪNG LẠI KHI ĐẠT LEVEL CHỈ ĐỊNH TRONG SUỐT CHU TRÌNH FARM KC
    local pMe = _G.RoleManager and _G.RoleManager.me
    local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
    local targetLvl = CS.UnityEngine.PlayerPrefs.GetInt("Mod_Farm_TargetLevel", 201)
    if _G.Bot_Running and curLvl >= targetLvl then
        Log(string.format(">>> [HOÀN THÀNH FARM KC]: Đạt cấp độ mục tiêu Lv %d/%d! Dừng Farm KC và chuyển tài khoản... <<<", curLvl, targetLvl), true)
        _G.Mod_FarmKCActive = false
        if _G.UpdateFarmKCBtnUI then pcall(_G.UpdateFarmKCBtnUI) end
        if _G.StopFarmKCRoutine then _G.StopFarmKCRoutine() end
        ReturnToLorencia()
        if _G.OnAccountReachLevelGoal then
            _G.OnAccountReachLevelGoal(curLvl, targetLvl)
        end
        return
    end

    if _G.CheckAndAutoBuyLearnSkills then _G.CheckAndAutoBuyLearnSkills(curLvl) end
    farmKcStateTime = farmKcStateTime + 0.5

    if farmKcState == "INIT" then
        farmKcState = "WAIT_MAP"
        farmKcStateTime = 0
        activeFarmBoss = nil
        lastBossCheckTime = 0
        DoEnterSecretRoom(function()
            farmKcState = "CHECK_BOSS"
            farmKcStateTime = 0
            lastBossCheckTime = 0
        end)

    elseif farmKcState == "CHECK_BOSS" then
        local boss = FindBossNuHoangBangGia()
        if boss and boss.hp and boss.hp > 0 then
            activeFarmBoss = boss
            _G.Mod_FarmKCCount = _G.Mod_FarmKCCount + 1
            farmKcState = "FIGHTING"
            farmKcStateTime = 0
            lastBossCheckTime = 0

            if _G.UpdateFarmKCBtnUI then _G.UpdateFarmKCBtnUI() end

            Log(string.format(">>> [FARM KC #%d]: PHÁT HIỆN NỮ HOÀNG BĂNG GIÁ! BẮT ĐẦU ĐÁNH! <<<", _G.Mod_FarmKCCount), true)

            pcall(function()
                if RoleManager and RoleManager.me and RoleManager.me.SetAutoTaskFight and AutoFightStrKey then
                    RoleManager.me:SetAutoTaskFight(AutoFightStrKey.AutoFight)
                end
            end)
            SaveOutput()
        else
            Log("[Farm KC] Phòng trống (Chưa có Boss)! Về Lorencia nghỉ trước khi vào lại...", false)
            farmKcState = "REST_LORENCIA"
            farmKcStateTime = 0
            ReturnToLorencia()
        end

    elseif farmKcState == "FIGHTING" then
        -- Tần suất quét trạng thái sống/chết của quái là mỗi 3s
        if farmKcStateTime - lastBossCheckTime >= 3.0 or farmKcStateTime >= 45.0 then
            lastBossCheckTime = farmKcStateTime
            local isAlive = false
            if activeFarmBoss then
                pcall(function()
                    if activeFarmBoss.hp and activeFarmBoss.hp > 0 and not activeFarmBoss.isDead then
                        isAlive = true
                    end
                end)
            end

            if not isAlive or farmKcStateTime >= 45.0 then
                Log(string.format(">>> BOSS #%d ĐÃ BỊ TIÊU DIỆT! CHỜ 2S NHẶT KC VÀ VẬT PHẨM... <<<", _G.Mod_FarmKCCount), true)
                farmKcState = "LOOTING"
                farmKcStateTime = 0
                SaveOutput()
            else
                pcall(function()
                    if RoleManager and RoleManager.me and RoleManager.me.SetAutoTaskFight and AutoFightStrKey then
                        if not (RoleManager.me.meAutoFight and RoleManager.me.meAutoFight.autoKey == AutoFightStrKey.AutoFight and RoleManager.me.TargetAvatar and not RoleManager.me.TargetAvatar.isDead) then RoleManager.me:SetAutoTaskFight(AutoFightStrKey.AutoFight) end
                    end
                end)
            end
        end

    elseif farmKcState == "LOOTING" then
        -- Chờ 5s sau khi diệt Boss để nhặt KC và vật phẩm rơi
        if VacuumAllMapDropItems then VacuumAllMapDropItems() end
        if farmKcStateTime >= 2.0 then
            local delaySec = tonumber(_G.Mod_QueenDelaySec) or 20
            Log(string.format("[Farm KC] Nhặt xong! Bay về bãi farm %ds...", delaySec), false)
            farmKcState = "REST_LORENCIA"
            farmKcStateTime = 0
            activeFarmBoss = nil
            ReturnToLorencia()
        end

    elseif farmKcState == "REST_LORENCIA" then
        -- Sau khi về Lorencia: Jiggle 1-2 nhịp +-1 ô cho đỡ lag, nghỉ 10s trước khi vào lại
        -- [BƯỚC 5]: Luôn kiểm tra mua các gói cường hóa ưu tiên bằng KC Khóa & đập đồ cho khỏe
        if _G.TickFarmBetweenQueenRuns then _G.TickFarmBetweenQueenRuns(farmKcStateTime) end; if farmKcStateTime >= 1.0 and farmKcStateTime < 1.6 then
            if AutoUseExpMedicine then AutoUseExpMedicine() end
            local curBindKC = GetCurrentRoleDiamonds and GetCurrentRoleDiamonds() or 0
            if curBindKC >= 120 then
                if AutoBuyNewServerExpMedicinePack then
                    AutoBuyNewServerExpMedicinePack(function()
                        if AutoBuyDailyDiamondGiftPacks then AutoBuyDailyDiamondGiftPacks() end
                        if AutoUseExpMedicine then AutoUseExpMedicine() end
                        if not _G.AutoEvenEnhanceRunning and AutoEvenEnhanceEquipments then
                            AutoEvenEnhanceEquipments(30)
                        end
                    end)
                elseif AutoBuyDailyDiamondGiftPacks then
                    AutoBuyDailyDiamondGiftPacks(function()
                        if AutoUseExpMedicine then AutoUseExpMedicine() end
                        if not _G.AutoEvenEnhanceRunning and AutoEvenEnhanceEquipments then
                            AutoEvenEnhanceEquipments(30)
                        end
                    end)
                end
            end
        end
        if farmKcStateTime >= 2.0 and farmKcStateTime < 2.6 then
            -- Jiggle nhịp 1: bước sang 142#123
            if not _G.TickFarmBetweenQueenRuns then JiggleLorencia(142, 123) end
        elseif farmKcStateTime >= 5.0 and farmKcStateTime < 5.6 then
            -- Jiggle nhịp 2: bước về 141#123
            if not _G.TickFarmBetweenQueenRuns then JiggleLorencia(141, 123) end
        end

        local delaySec = tonumber(_G.Mod_QueenDelaySec) or 20
        if farmKcStateTime >= delaySec then
            Log(string.format("[Farm KC] Đủ %ds! Bay vào Nữ Hoàng...", delaySec), false)
            farmKcState = "WAIT_MAP"
            farmKcStateTime = 0
            DoEnterSecretRoom(function()
                farmKcState = "CHECK_BOSS"
                farmKcStateTime = 0
                lastBossCheckTime = 0
            end)
        end

    elseif farmKcState == "WAIT_MAP" then
        if farmKcStateTime >= 6.0 then
            farmKcState = "CHECK_BOSS"
            farmKcStateTime = 0
            lastBossCheckTime = 0
        end
    end
end

_G.StartFarmKCRoutine = function()
    if not _G.Bot_Running or _G.Bot_PauseTask then return end
    if _G.Mod_FarmKCRunning and _G.Mod_FarmKCTimer then return end
    _G.Mod_FarmKCRunning = true
    farmKcState = "INIT"
    farmKcStateTime = 0
    activeFarmBoss = nil

    Log("=========================================================================", true)
    Log(string.format(">>> BẮT ĐẦU CHU TRÌNH TỰ ĐỘNG FARM KIM CƯƠNG (BOSS PHÚC LỢI TẦNG 1) <<<"), true)
    Log("=========================================================================", true)

    if _G.Mod_FarmKCTimer then
        pcall(function() Timer.Stop(_G.Mod_FarmKCTimer) end)
        _G.Mod_FarmKCTimer = nil
    end

    _G.Mod_FarmKCTimer = Timer.StartLoop(0.5, -1, function()
        pcall(FarmKCStepLoop)
    end)

    -- Tự động kích hoạt chu trình nâng cấp 30s chạy song song cùng Farm KC
    if StartGlobal30sUpgradePipeline then
        StartGlobal30sUpgradePipeline()
    elseif _G.StartGlobal30sUpgradePipeline then
        _G.StartGlobal30sUpgradePipeline()
    end

    SaveOutput()
end

_G.StopFarmKCRoutine = function()
    _G.Mod_FarmKCRunning = false
    if _G.Mod_FarmKCTimer then
        pcall(function() Timer.Stop(_G.Mod_FarmKCTimer) end)
        _G.Mod_FarmKCTimer = nil
    end
    Log("[-] ĐÃ DỪNG CHU TRÌNH FARM KIM CƯƠNG!", true)
    SaveOutput()
end

-- =========================================================================
-- [MOD FEATURE]: QUY TRÌNH TỰ ĐỘNG BUG NHIỆM VỤ NỮ HOÀNG BĂNG GIÁ (LV >= 101)
-- Mô tả:
--   1. Chặn nhận nhiệm vụ Chính tuyến "Cấp đạt 100" (ID 3108), cày lên Lv >= 101.
--   2. Mua hết các gói quà KC Khóa ưu tiên (Mở SV / Phúc Lợi Ngày), nhận thư, mở rương, mặc & cường hóa đồ.
--   3. Vào đánh 1 con Boss Phúc Lợi Tân Thủ: Nữ Hoàng Băng Giá (ID 210100100, Map 2101000).
--      Nhiệm vụ nhánh "Tiêu diệt BOSS Phúc Lợi-Nữ Hoàng Băng Giá" (ID 3103) chuyển sang Hoàn Thành (1/1),
--      chặn tuyệt đối không nhận thưởng. Lúc này Boss Phúc Lợi Tầng 1 hiển thị 3 con Nữ Hoàng thường (210100101).
--   4. Vào Map 2101001 đánh 2 con Nữ Hoàng thường (lượt đánh giảm từ 3 về 1), thoát khỏi phó bản Phúc Lợi
--      về Lorencia, bấm nhận thưởng nhiệm vụ chính tuyến "Cấp đạt Lv100" (ID 3108).
--      Nhiệm vụ Boss Phúc Lợi Tân Thủ (3103) sẽ bị bug quay về 0/1 vĩnh viễn!
--   5. Kích hoạt chu trình Auto Farm KC liên tục, vừa farm vừa mua gói cường hóa bằng KC Khóa & đập đồ.
--   6. Nếu đã qua Lv 101 mà không có nhiệm vụ để bug thì fallback về bãi quái tốt nhất để farm đến Lv chỉ định.
-- =========================================================================
_G.Bot_AllowClaimTask3108 = _G.Bot_AllowClaimTask3108 or false
_G.Bot_AllowClaimTask3103 = _G.Bot_AllowClaimTask3103 or false
_G.Bot_QueenBugUnavailable = _G.Bot_QueenBugUnavailable or false
_G.Bot_QueenBugState = _G.Bot_QueenBugState or "IDLE"
_G.Bot_QueenBugStateTime = _G.Bot_QueenBugStateTime or 0
_G.Bot_NormalQueenKillCount = _G.Bot_NormalQueenKillCount or 0
_G.Bot_NormalQueenSpotIdx = _G.Bot_NormalQueenSpotIdx or 1
_G.Bot_QueenBugActiveBoss = nil

local NORMAL_QUEEN_SPOTS = {
    { transferId = 210100101, groupId = 2101001, posStr = "15_238", x = 15, y = 238 },
    { transferId = 210100102, groupId = 2101001, posStr = "16_194", x = 16, y = 194 },
    { transferId = 210100103, groupId = 2101001, posStr = "67_234", x = 67, y = 234 },
}

local function GetQueenBranchTaskInfo()
    local foundTask, foundId, foundState = nil, nil, nil
    pcall(function()
        if not _G.TaskData then return end
        local t = _G.TaskData.GetTaskById and (_G.TaskData.GetTaskById(3103) or _G.TaskData.GetTaskById(20006))
        if not t and _G.TaskData.AllTasks then
            t = _G.TaskData.AllTasks[3103] or _G.TaskData.AllTasks[20006]
        end
        if not t and _G.TaskData.activeTasks then
            t = _G.TaskData.activeTasks[3103] or _G.TaskData.activeTasks[20006]
        end
        if not t and _G.TaskData.GetBranchTask then
            local bList = _G.TaskData.GetBranchTask()
            if bList then
                for _, bt in ipairs(bList) do
                    local bId = bt and (bt.taskId or (bt.GetId and bt:GetId()))
                    local bName = tostring((bt and bt.GetName and bt:GetName()) or "")
                    if bId == 3103 or bId == 20006 or string.find(bName, "Nữ Hoàng Băng Giá") then
                        t = bt
                        break
                    end
                end
            end
        end
        if t then
            foundTask = t
            foundId = tonumber(t.taskId or (t.GetId and t:GetId()) or 3103)
            foundState = tonumber((t.GetState and t:GetState()) or t.state or 0)
        end
    end)
    return foundTask, foundId, foundState
end
_G.GetQueenBranchTaskInfo = GetQueenBranchTaskInfo

local function GetMainTask3108Info()
    local foundTask, foundState = nil, nil
    pcall(function()
        if not _G.TaskData then return end
        local t = _G.TaskData.GetTaskById and _G.TaskData.GetTaskById(3108)
        if not t and _G.TaskData.AllTasks then t = _G.TaskData.AllTasks[3108] end
        if not t and _G.TaskData.activeTasks then t = _G.TaskData.activeTasks[3108] end
        if not t and _G.TaskData.GetOrderMainTask then
            local m = _G.TaskData.GetOrderMainTask()
            local mId = m and tonumber(m.taskId or (m.GetId and m:GetId()))
            if mId == 3108 then t = m end
        end
        if t then
            foundTask = t
            foundState = tonumber((t.GetState and t:GetState()) or t.state or 0)
        end
    end)
    return foundTask, foundState
end
_G.GetMainTask3108Info = GetMainTask3108Info

local function GetSecretBossFloor1RemainCount()
    local rem = nil
    pcall(function()
        if _G.RefreshData and _G.RefreshData.GetInstanceCount then
            local c = _G.RefreshData.GetInstanceCount(2440600)
            if c ~= nil then
                rem = tonumber(c)
            end
        end
    end)
    if rem == nil then
        rem = math.max(0, 3 - (_G.Bot_NormalQueenKillCount or 0))
    end
    return rem
end
_G.GetSecretBossFloor1RemainCount = GetSecretBossFloor1RemainCount

local function DoEnterNormalSecretFloor1(spotIdx)
    if not _G.Bot_Running or _G.Bot_PauseTask then return end
    if DismissBlockers then DismissBlockers() end
    spotIdx = ((tonumber(spotIdx) or 1) - 1) % #NORMAL_QUEEN_SPOTS + 1
    local spot = NORMAL_QUEEN_SPOTS[spotIdx]

    pcall(function()
        if _G.networkRequest then
            if _G.networkRequest.ReqGetBossMapAndCount then _G.networkRequest.ReqGetBossMapAndCount() end
            if _G.networkRequest.ReqInstanceCoolDown then _G.networkRequest.ReqInstanceCoolDown(1106) end
            if _G.networkRequest.ReqBossStateByType and _G.MonsterBossType then
                _G.networkRequest.ReqBossStateByType(_G.MonsterBossType.secretBoss)
            end
        end
    end)

    -- Chọn spot đang có Boss sống nếu secretBossTimeTab có dữ liệu
    pcall(function()
        if _G.TranScriptData and _G.TranScriptData.secretBossTimeTab and _G.Time and _G.Time.GetServerSecondTime then
            local nowSec = _G.Time.GetServerSecondTime()
            for idx, s in ipairs(NORMAL_QUEEN_SPOTS) do
                local timeKey = "210100101" .. tostring(s.transferId)
                local cdEnd = _G.TranScriptData.secretBossTimeTab[timeKey]
                if not cdEnd or (cdEnd - nowSec) <= 0 then
                    spot = s
                    _G.Bot_NormalQueenSpotIdx = idx
                    break
                end
            end
        end
    end)

    local curMap = tonumber((_G.SceneData and _G.SceneData.mapId) or 0) or 0
    if curMap == 2101001 then
        -- Đã ở trong Map 2101001 -> Di chuyển sang tọa độ Boss tiếp theo trên cùng bản đồ
        Log(string.format("[Bug Nữ Hoàng] Đang ở Map 2101001 -> Di chuyển tới điểm Boss thường #%d (%d#%d)...",
            spotIdx, spot.x, spot.y), true)
        pcall(function()
            local tempPoint = _G.PathFinderManager and _G.PathFinderManager.GetCalcPosData and _G.PathFinderManager.GetCalcPosData(spot.posStr)
            if _G.PathFinderManager and _G.PathFinderManager.JumpMapToMoveToPos and tempPoint then
                _G.PathFinderManager.JumpMapToMoveToPos(2101001, tempPoint, nil, nil, nil, (_G.Purpose and _G.Purpose.None) or 0, function()
                    if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
                        _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.AutoFight)
                    end
                end, 2, true)
            elseif _G.PathFinderManager and _G.PathFinderManager.MoveToPos then
                _G.PathFinderManager.MoveToPos(2101001, Vector2(spot.x, spot.y))
            end
            if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.base and _G.RoleManager.me.base.LineMoveTo then
                _G.RoleManager.me.base:LineMoveTo(Vector2(spot.x, spot.y), 1)
            end
        end)
    else
        -- Đang ở ngoài (Lorencia 1001) -> Tiến vào Map 2101001 qua transferId của 1 trong 3 con Nữ Hoàng thường
        Log(string.format("[Bug Nữ Hoàng] Tiến vào Map 2101001 (Transfer %d | Tọa độ %d#%d) để đánh Nữ Hoàng thường...",
            spot.transferId, spot.x, spot.y), true)
        pcall(function()
            local tempPoint = _G.PathFinderManager and _G.PathFinderManager.GetCalcPosData and _G.PathFinderManager.GetCalcPosData(spot.posStr)
            if _G.PathFinderManager and _G.PathFinderManager.JumpMapToMoveToPos and tempPoint then
                _G.PathFinderManager.JumpMapToMoveToPos(2101001, tempPoint, nil, nil, nil, (_G.Purpose and _G.Purpose.None) or 0, function()
                    if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
                        _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.AutoFight)
                    end
                end, 2, true)
            elseif _G.PathFinderManager and _G.PathFinderManager.FlyTransferScene then
                _G.PathFinderManager.FlyTransferScene(spot.transferId)
            end
        end)
    end
    SaveOutput()
end

local function CheckAndRunQueenBossBug(curLvl, targetLvl)
    if _G.CheckAndRunQueenBossBugLv80 then return _G.CheckAndRunQueenBossBugLv80(curLvl, targetLvl) end; if not _G.Mod_BugQuestActive or _G.Bot_QueenBugUnavailable or (tonumber(curLvl) or 0) < 80 then
        return false
    end

    local qTask, qTaskId, qState = GetQueenBranchTaskInfo()
    local m3108, m3108State = GetMainTask3108Info()

    -- Nhận diện nhanh: Nếu NV Chính 3108 đã nộp (không còn ở trạng thái 0/1/2) VÀ NV Nhánh 3103 đang ở trạng thái 1 (0/1)
    -- => Nhiệm vụ Nữ Hoàng ĐÃ BỊ BUG THÀNH CÔNG từ trước! Bật thẳng Auto Farm KC!
    local is3108ActiveOrCompleted = (m3108 ~= nil and (m3108State == 0 or m3108State == 1 or m3108State == 2))
    if _G.CheckAndAutoBuyLearnSkills then _G.CheckAndAutoBuyLearnSkills(curLvl) end
    if _G.Bot_QueenBugState == "DONE" then
        _G.Mod_FarmKCActive = true
        if _G.UpdateFarmKCBtnUI then pcall(_G.UpdateFarmKCBtnUI) end
        if not _G.Mod_FarmKCRunning and _G.StartFarmKCRoutine then
            _G.StartFarmKCRoutine()
        end
        return true
    end
    if curLvl >= 100 and (not is3108ActiveOrCompleted or m3108State == 1) and qTask ~= nil and qState == 2 and _G.Bot_QueenBugState == "IDLE" then
        Log(">>> [PHÁT HIỆN NV 3108 ĐÃ BUG (STATE=1) & NV 3103 ĐANG CHỜ HOÀN THÀNH]: Chuyển thẳng sang ấn hoàn thành NV 3103! <<<", true)
        _G.Bot_AllowClaimTask3108 = false
        _G.Bot_QueenBugState = "PHASE4_CLAIM_3103_AND_VERIFY"
        _G.Bot_QueenBugStateTime = 0
        _G.Bot_LastClaim3103AttemptTime = -10
        return true
    end
    if curLvl >= 100 and (not is3108ActiveOrCompleted or m3108State == 1) and qTask ~= nil and qState == 1 and _G.Bot_QueenBugState == "IDLE" then
        Log("=========================================================================", true)
        Log(string.format(">>> [PHÁT HIỆN NV NỮ HOÀNG ĐÃ BUG (0/1) TẠI LV %d]: Kích hoạt ngay AUTO FARM KC đến Lv %d! <<<", curLvl, targetLvl), true)
        Log("=========================================================================", true)
        _G.Bot_QueenBugState = "DONE"
        _G.Mod_FarmKCActive = true
        if _G.UpdateFarmKCBtnUI then pcall(_G.UpdateFarmKCBtnUI) end
        if _G.StartFarmKCRoutine then _G.StartFarmKCRoutine() end
        return true
    end

    -- Nếu đã qua Lv 101 mà KHÔNG còn NV 3108 và cũng KHÔNG có NV Nhánh 3103 -> Không thể bug, quay về cơ chế cũ farm bãi quái tốt nhất!
    if _G.Bot_QueenBugState == "IDLE" and not is3108ActiveOrCompleted and qTask == nil then
        Log(string.format(">>> [LV %d - KHÔNG CÓ NV BUG NỮ HOÀNG]: Nhân vật đã qua Lv 101 và không có NV 3108/3103 -> Chuyển sang cày bãi quái tốt nhất đến Lv %d! <<<",
            curLvl, targetLvl), true)
        SaveOutput()
        _G.Bot_QueenBugUnavailable = true
        return false
    end

    -- Đảm bảo tạm dừng AutoTask mặc định của game trong lúc đang chạy kịch bản Bug Nữ Hoàng
    pcall(function()
        if _G.AutoTaskManage then
            if _G.AutoTaskManage.SetAutoTask then _G.AutoTaskManage.SetAutoTask(false) end
            if _G.AutoTaskManage.SetCurAutoTaskState then _G.AutoTaskManage.SetCurAutoTaskState(false) end
        end
        if _G.TaskManager and _G.TaskManager.TaskPathStop then
            _G.TaskManager.TaskPathStop()
        end
    end)

    local dt = 0.3
    _G.Bot_QueenBugStateTime = (_G.Bot_QueenBugStateTime or 0) + dt

    -- -------------------------------------------------------------------------
    -- BƯỚC 2: MUA HẾT GÓI QUÀ KC KHÓA, NHẬN THƯ, MỞ HỘP, THAY ĐỒ & CƯỜNG HÓA
    -- -------------------------------------------------------------------------
    if _G.Bot_QueenBugState == "IDLE" then
        _G.Bot_QueenBugState = (qState == 2) and "PHASE3_EXIT_AND_CLAIM_3108" or "PHASE1_ENTER_NEWBIE_BOSS"
        _G.Bot_QueenBugStateTime = 0
        _G.Bot_NormalQueenKillCount = 0
        _G.Bot_NormalQueenSpotIdx = 1

        -- Dừng ngay đánh quái ngoài bãi & về Lorencia để không bị lên Lv 100 ngoài bãi trước khi vào Map Nữ Hoàng
        pcall(function()
            local me = _G.RoleManager and _G.RoleManager.me
            if me then
                if me.StopMove then me:StopMove() end
                if me.SetAutoTaskFight and _G.AutoFightStrKey then me:SetAutoTaskFight(_G.AutoFightStrKey.UnAutoFight) end
                if me.SetAutoHookFight then me:SetAutoHookFight(false) end
                if me.meAutoFight and me.meAutoFight.SetAutoFightHookStart then me.meAutoFight:SetAutoFightHookStart(false) end
            end
            if _G.QiJiHelperData and _G.QiJiHelperData.SetAutoFightData then _G.QiJiHelperData.SetAutoFightData(false) end
        end)
        local curMapAt99 = tonumber((_G.SceneData and _G.SceneData.mapId) or 0) or 0
        if false and curMapAt99 ~= 1001 and curMapAt99 ~= 2101000 then
            ReturnToLorencia()
        end

        Log("=========================================================================", true)
        Log(string.format(">>> [BƯỚC 1 & 2 - BUG NỮ HOÀNG (LV %d)]: Chặn nhận NV 3108 -> Mua gói KC Khóa, nhận thư & đập đồ tối đa! <<<", curLvl), true)
        Log("=========================================================================", true)
        SaveOutput()

        -- Nếu NV 3103 đang ở trạng thái Acceptable (0) thì nhận trước
        if qTask and qState == 0 and _G.networkRequest and _G.networkRequest.ReqAcceptTask then
            pcall(function() _G.networkRequest.ReqAcceptTask(qTaskId or 3103) end)
        end

        if AutoClaimCommunityWelfareAndMail then
            if false then AutoClaimCommunityWelfareAndMail(function()
                if AutoUseExpMedicine then AutoUseExpMedicine() end
                if StartStep5_MailAndUpgrade then
                    StartStep5_MailAndUpgrade()
                elseif RunPeriodicUpgradeCycle then
                    _G.RunPeriodicUpgradeCycle()
                end
            end)
            end elseif false then
            StartStep5_MailAndUpgrade()
        end
        return true

    elseif _G.Bot_QueenBugState == "WAIT_PREPARE" then
        if _G.Bot_QueenBugStateTime >= 9.0 then
            if qState == 2 then
                -- NV 3103 đã ở trạng thái Hoàn thành (1/1) -> Chuyển thẳng sang Bước 4 (Đánh 2 con Nữ Hoàng thường)
                Log(">>> [BUG NỮ HOÀNG]: NV 3103 đã đạt 1/1 -> Chuyển sang Bước 4: Đánh 2 con Nữ Hoàng thường (giảm lượt 3 -> 1)! <<<", true)
                -- _G.Bot_QueenBugState = "PHASE2_ENTER_NORMAL_BOSS"
                _G.Bot_QueenBugState = "PHASE3_EXIT_AND_CLAIM_3108"
                _G.Bot_QueenBugStateTime = 0
            else
                -- NV 3103 đang ở 0/1 -> Bước 3: Vào đánh 1 con Nữ Hoàng Tân Thủ (210100100)
                Log(">>> [BƯỚC 3 - BUG NỮ HOÀNG]: Đã nâng cấp đồ xong! Vào đánh Boss Phúc Lợi Tân Thủ: Nữ Hoàng Băng Giá (210100100)! <<<", true)
                _G.Bot_QueenBugState = "PHASE1_ENTER_NEWBIE_BOSS"
                _G.Bot_QueenBugStateTime = 0
            end
            SaveOutput()
        end
        return true

    -- -------------------------------------------------------------------------
    -- BƯỚC 3: ĐÁNH 1 CON NỮ HOÀNG TÂN THỦ (210100100 - MAP 2101000) & CHẶN NHẬN THƯỞNG NV 3103
    -- -------------------------------------------------------------------------
    elseif _G.Bot_QueenBugState == "PHASE1_ENTER_NEWBIE_BOSS" then
        _G.Bot_QueenBugState = "PHASE1_FIGHT_NEWBIE_BOSS"
        _G.Bot_QueenBugStateTime = 0
        _G.Bot_QueenBugActiveBoss = nil
        DoEnterSecretRoom(function()
            pcall(function()
                if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
                    _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.AutoFight)
                end
            end)
        end)
        return true

    elseif _G.Bot_QueenBugState == "PHASE1_FIGHT_NEWBIE_BOSS" then
        -- Nếu NV 3103 đã chuyển sang Completed (state == 2) -> Đã tiêu diệt xong Nữ Hoàng Tân Thủ!
        if qState == 2 then
            Log(">>> [BƯỚC 3 HOÀN TẤT]: NV Tiêu diệt BOSS Phúc Lợi-Nữ Hoàng Băng Giá đã Hoàn Thành (Chặn nhận thưởng)! Chờ 5s nhặt đồ... <<<", true)
            SaveOutput()
            _G.Bot_QueenBugState = "PHASE3_EXIT_AND_CLAIM_3108"
            _G.Bot_QueenBugStateTime = 0
            return true
        end

        local curMap = tonumber((_G.SceneData and _G.SceneData.mapId) or 0) or 0
        if curMap == 2101000 then
            local boss = FindBossNuHoangBangGia()
            if boss and boss.hp and boss.hp > 0 then
                _G.Bot_QueenBugActiveBoss = boss
                pcall(function()
                    if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
                        _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.AutoFight)
                    end
                end)
            elseif _G.Bot_QueenBugActiveBoss then
                local isAlive = false
                pcall(function()
                    if _G.Bot_QueenBugActiveBoss.hp and _G.Bot_QueenBugActiveBoss.hp > 0 and not _G.Bot_QueenBugActiveBoss.isDead then
                        isAlive = true
                    end
                end)
                if not isAlive then
                    Log(">>> [BƯỚC 3 HOÀN TẤT]: Đã diệt Nữ Hoàng Tân Thủ (210100100)! Chờ 5s nhặt đồ rồi thoát ra đánh 2 Boss thường... <<<", true)
                    SaveOutput()
                    _G.Bot_QueenBugState = "PHASE3_EXIT_AND_CLAIM_3108"
                    _G.Bot_QueenBugStateTime = 0
                    return true
                end
            end
        elseif _G.Bot_QueenBugStateTime >= 10.0 then
            -- Chưa vào được Map 2101000 sau 10s -> Thử vào lại
            _G.Bot_QueenBugState = "PHASE1_ENTER_NEWBIE_BOSS"
            _G.Bot_QueenBugStateTime = 0
        end
        return true

    elseif _G.Bot_QueenBugState == "PHASE1_LOOT_AND_EXIT" then
        if VacuumAllMapDropItems then VacuumAllMapDropItems() end
        if _G.Bot_QueenBugStateTime >= 5.0 and _G.Bot_QueenBugStateTime < 5.5 then
            Log("[Bug Nữ Hoàng] Đã nhặt xong đồ Nữ Hoàng Tân Thủ -> Thoát Map 2101000 để mở 3 con Nữ Hoàng thường (Map 2101001)...", true)
            ReturnToLorencia()
        elseif _G.Bot_QueenBugStateTime >= 8.5 then
            local curMap = tonumber((_G.SceneData and _G.SceneData.mapId) or 0) or 0
            if curMap ~= 2101000 then
                -- _G.Bot_QueenBugState = "PHASE2_ENTER_NORMAL_BOSS"
                _G.Bot_QueenBugState = "PHASE3_EXIT_AND_CLAIM_3108"
                _G.Bot_QueenBugStateTime = 0
            else
                ReturnToLorencia()
                _G.Bot_QueenBugStateTime = 5.5
            end
        end
        return true

    -- -------------------------------------------------------------------------
    --     -- BƯỚC 4A: ĐÁNH 2 CON NỮ HOÀNG THƯỜNG (210100101 - MAP 2101001) ĐỂ LƯỢT GIẢM TỪ 3 VỀ 1
    --     -- -------------------------------------------------------------------------
    --     elseif _G.Bot_QueenBugState == "PHASE2_ENTER_NORMAL_BOSS" then
    --         local remCount = GetSecretBossFloor1RemainCount()
    --         if remCount <= 1 or (_G.Bot_NormalQueenKillCount or 0) >= 2 then

    --                 remCount, _G.Bot_NormalQueenKillCount or 0), true)
    --             SaveOutput()
    --             _G.Bot_QueenBugState = "PHASE3_EXIT_AND_CLAIM_3108"
    --             _G.Bot_QueenBugStateTime = 0
    --             return true
    --         end

    --         _G.Bot_QueenBugState = "PHASE2_FIGHT_NORMAL_BOSS"
    --         _G.Bot_QueenBugStateTime = 0
    --         _G.Bot_QueenBugActiveBoss = nil
    --         _G.Bot_NormalBossStartRemCount = remCount
    --         DoEnterNormalSecretFloor1(_G.Bot_NormalQueenSpotIdx)
    --         return true

    --     elseif _G.Bot_QueenBugState == "PHASE2_FIGHT_NORMAL_BOSS" then
    --         local curMap = tonumber((_G.SceneData and _G.SceneData.mapId) or 0) or 0
    --         local remCount = GetSecretBossFloor1RemainCount()

    --         -- Nếu số lượt còn lại trên Server đã giảm về <= 1
    --         if remCount <= 1 then

    --             pcall(function()
    --                 if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
    --                     _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.UnAutoFight)
    --                 end
    --             end)
    --             _G.Bot_NormalQueenKillCount = 2
    --             _G.Bot_QueenBugState = "PHASE2_LOOT_NORMAL_BOSS"
    --             _G.Bot_QueenBugStateTime = 0
    --             return true
    --         end

    --         if curMap == 2101001 then
    --             local boss = FindBossNuHoangBangGia()
    --             if boss and boss.hp and boss.hp > 0 then
    --                 if not _G.Bot_QueenBugActiveBoss then
    --                     _G.Bot_QueenBugActiveBoss = boss

    --                         (_G.Bot_NormalQueenKillCount or 0) + 1, remCount), true)
    --                     SaveOutput()
    --                 end
    --                 pcall(function()
    --                     if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
    --                         _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.AutoFight)
    --                     end
    --                 end)
    --             elseif _G.Bot_QueenBugActiveBoss then
    --                 local isAlive = false
    --                 pcall(function()
    --                     if _G.Bot_QueenBugActiveBoss.hp and _G.Bot_QueenBugActiveBoss.hp > 0 and not _G.Bot_QueenBugActiveBoss.isDead then
    --                         isAlive = true
    --                     end
    --                 end)
    --                 if not isAlive then
    --                     _G.Bot_NormalQueenKillCount = (_G.Bot_NormalQueenKillCount or 0) + 1
    --                     pcall(function()
    --                         if _G.networkRequest and _G.networkRequest.ReqGetBossMapAndCount then
    --                             _G.networkRequest.ReqGetBossMapAndCount()
    --                         end
    --                     end)
    --                     if (_G.Bot_NormalQueenKillCount or 0) >= 2 then
    --                         pcall(function()
    --                             if _G.RoleManager and _G.RoleManager.me and _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
    --                                 _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.UnAutoFight)
    --                             end
    --                         end)
    --                     end

    --                     SaveOutput()
    --                     _G.Bot_QueenBugActiveBoss = nil
    --                     _G.Bot_QueenBugState = "PHASE2_LOOT_NORMAL_BOSS"
    --                     _G.Bot_QueenBugStateTime = 0
    --                     return true
    --                 end
    --             else
    --                 -- Chưa thấy Boss ở tọa độ hiện tại sau 6s -> Chuyển sang tọa độ tiếp theo trong 3 điểm trên Map 2101001
    --                 if _G.Bot_QueenBugStateTime >= 6.0 then
    --                     _G.Bot_NormalQueenSpotIdx = ((_G.Bot_NormalQueenSpotIdx or 1) % #NORMAL_QUEEN_SPOTS) + 1
    --                     _G.Bot_QueenBugState = "PHASE2_ENTER_NORMAL_BOSS"
    --                     _G.Bot_QueenBugStateTime = 0
    --                 end
    --             end
    --         elseif _G.Bot_QueenBugStateTime >= 8.0 then
    --             -- Chưa vào được Map 2101001 -> Thử gọi vào lại
    --             if curMap == 2101000 then
    --                 ReturnToLorencia()
    --             end
    --             _G.Bot_QueenBugState = "PHASE2_ENTER_NORMAL_BOSS"
    --             _G.Bot_QueenBugStateTime = 0
    --         end
    --         return true

    --     elseif _G.Bot_QueenBugState == "PHASE2_LOOT_NORMAL_BOSS" then
    --         if VacuumAllMapDropItems then VacuumAllMapDropItems() end
    --         if _G.Bot_QueenBugStateTime >= 5.0 then
    --             local remCount = GetSecretBossFloor1RemainCount()
    --             if remCount <= 1 or (_G.Bot_NormalQueenKillCount or 0) >= 2 then

    --                 SaveOutput()
    --                 _G.Bot_QueenBugState = "PHASE3_EXIT_AND_CLAIM_3108"
    --                 _G.Bot_QueenBugStateTime = 0
    --             else
    --                 _G.Bot_NormalQueenSpotIdx = ((_G.Bot_NormalQueenSpotIdx or 1) % #NORMAL_QUEEN_SPOTS) + 1
    --                 _G.Bot_QueenBugState = "PHASE2_ENTER_NORMAL_BOSS"
    --                 _G.Bot_QueenBugStateTime = 0
    --             end
    --         end
    --         return true

    -- -------------------------------------------------------------------------
    -- BƯỚC 4B: THOÁT KHỎI PHÓ BẢN PHÚC LỢI & BẤM NHẬN NHIỆM VỤ CHÍNH TUYẾN CẤP ĐẠT LV100 (3108)
    -- -------------------------------------------------------------------------
    elseif _G.Bot_QueenBugState == "PHASE3_EXIT_AND_CLAIM_3108" then
        local curMap = tonumber((_G.SceneData and _G.SceneData.mapId) or 0) or 0
        if VacuumAllMapDropItems then VacuumAllMapDropItems() end
        if curMap ~= 2101000 then
            if _G.Bot_QueenBugStateTime < 0.5 or _G.Bot_QueenBugStateTime >= 5.0 then
                _G.Bot_QueenBugStateTime = 0.5
                Log("[Bug Nữ Hoàng] Đưa nhân vật vào đứng trong Map Boss Tân Thủ (2101000) để bug NV Lv100 (3108)...", true)
                DoEnterSecretRoom()
            end
            return true
        end
        if false then
            if _G.Bot_QueenBugStateTime < 0.5 or _G.Bot_QueenBugStateTime >= 4.0 then
                _G.Bot_QueenBugStateTime = 0.5
                pcall(function()
                    if _G.RoleManager and _G.RoleManager.me then
                        if _G.RoleManager.me.StopMove then _G.RoleManager.me:StopMove() end
                        if _G.RoleManager.me.SetAutoTaskFight and _G.AutoFightStrKey then
                            _G.RoleManager.me:SetAutoTaskFight(_G.AutoFightStrKey.UnAutoFight)
                        end
                    end
                end)
                ReturnToLorencia()
            end
            return true
        end

        -- Đang đứng trực tiếp trong Map Boss Tân Thủ (2101000) và NV 3103 đã Hoàn thành: Ấn nhận thưởng NV Lv100 (3108) để bug luôn!
        if _G.Bot_QueenBugStateTime >= 2.0 and (m3108State == 2 or curLvl >= 100) then
            _G.Bot_AllowClaimTask3108 = true
            Log("=========================================================================", true)
            Log(">>> [BƯỚC 4A - BUG TẠI MAP BOSS TÂN THỦ (2101000)]: NV Boss Phúc Lợi đã Hoàn Thành -> ẤN HOÀN THÀNH NV CHÍNH TUYẾN 'CẤP ĐẠT LV100' (ID 3108) ĐỂ BUG LUÔN! <<<", true)
            Log("=========================================================================", true)
            SaveOutput()

            pcall(function()
                if _G.networkRequest then
                    if _G.networkRequest.ReqCompleteTask then _G.networkRequest.ReqCompleteTask(3108) end
                    if _G.networkRequest.ReqSubmitTask then _G.networkRequest.ReqSubmitTask(3108) end
                end
                if _G.NetManager and _G.TaskMessage then
                    if _G.TaskMessage.ReqCompleteTask then _G.NetManager.Send(_G.TaskMessage.ReqCompleteTask, { taskId = 3108, id = 3108 }) end
                    if _G.TaskMessage.ReqSubmitTask then _G.NetManager.Send(_G.TaskMessage.ReqSubmitTask, { taskId = 3108, id = 3108 }) end
                end
                if _G.EventManager and _G.Event then
                    if _G.Event.Task_BtnRewardClick then _G.EventManager.Dispatch(_G.Event.Task_BtnRewardClick, 3108) end
                    if _G.Event.Task_BtnSubmitClick then _G.EventManager.Dispatch(_G.Event.Task_BtnSubmitClick, 3108) end
                end
            end)

            _G.Bot_QueenBugState = "PHASE3_VERIFY_3108_BUG"
            _G.Bot_QueenBugStateTime = 0
        end
        return true

    -- -------------------------------------------------------------------------
    -- BƯỚC 5: KÍCH HOẠT CHU TRÌNH AUTO FARM KC LIÊN TỤC ĐẾN LEVEL CHỈ ĐỊNH
    -- -------------------------------------------------------------------------
    elseif _G.Bot_QueenBugState == "PHASE3_VERIFY_3108_BUG" then
        -- Kiểm tra tính bug của nhiệm vụ Lv100 (3108): Hiển thị là Đang Tiến Hành (state == 1)
        if m3108State == 1 or (not m3108 and _G.Bot_QueenBugStateTime >= 1.5) then
            _G.Bot_AllowClaimTask3108 = false
            Log("=========================================================================", true)
            Log(string.format(">>> [KIỂM TRA BUG NV LV100 (3108) THÀNH CÔNG]: Trạng thái hiển thị Đang Tiến Hành (state=%s)! Chuyển sang ấn hoàn thành NV Boss Phúc Lợi Tân Thủ (3103)... <<<", tostring(m3108State)), true)
            Log("=========================================================================", true)
            SaveOutput()
            _G.Bot_QueenBugState = "PHASE4_CLAIM_3103_AND_VERIFY"
            _G.Bot_QueenBugStateTime = 0
            _G.Bot_LastClaim3103AttemptTime = -10
        elseif _G.Bot_QueenBugStateTime >= 2.5 then
            -- Nếu vẫn ở state == 2 sau 2.5s -> Gửi lại lệnh hoàn thành NV 3108
            _G.Bot_AllowClaimTask3108 = true
            Log("[Bug Nữ Hoàng] Nhắc lại lệnh hoàn thành NV Lv100 (3108) để kích hoạt trạng thái Đang Tiến Hành...", true)
            pcall(function()
                if _G.networkRequest then
                    if _G.networkRequest.ReqCompleteTask then _G.networkRequest.ReqCompleteTask(3108) end
                    if _G.networkRequest.ReqSubmitTask then _G.networkRequest.ReqSubmitTask(3108) end
                end
                if _G.NetManager and _G.TaskMessage then
                    if _G.TaskMessage.ReqCompleteTask then _G.NetManager.Send(_G.TaskMessage.ReqCompleteTask, { taskId = 3108, id = 3108 }) end
                    if _G.TaskMessage.ReqSubmitTask then _G.NetManager.Send(_G.TaskMessage.ReqSubmitTask, { taskId = 3108, id = 3108 }) end
                end
                if _G.EventManager and _G.Event then
                    if _G.Event.Task_BtnRewardClick then _G.EventManager.Dispatch(_G.Event.Task_BtnRewardClick, 3108) end
                    if _G.Event.Task_BtnSubmitClick then _G.EventManager.Dispatch(_G.Event.Task_BtnSubmitClick, 3108) end
                end
            end)
            _G.Bot_QueenBugStateTime = 0
        end
        return true

    elseif _G.Bot_QueenBugState == "PHASE4_CLAIM_3103_AND_VERIFY" then
        -- Kiểm tra tính bug của nhiệm vụ Boss Phúc Lợi Tân Thủ (3103 / 20006): Hiển thị là Đang Tiến Hành (qState == 1)
        if qState == 1 and _G.Bot_QueenBugStateTime >= 0.5 then
            _G.Bot_AllowClaimTask3103 = false
            _G.Bot_AllowClaimTask3108 = false
            _G.Bot_QueenBugState = "DONE"
            _G.Mod_FarmKCActive = true
            if _G.UpdateFarmKCBtnUI then pcall(_G.UpdateFarmKCBtnUI) end
            Log("=========================================================================", true)
            Log(string.format(">>> [BƯỚC 5 - BUG NV BOSS PHÚC LỢI TÂN THỦ (3103) THÀNH CÔNG]: Trạng thái hiển thị Đang Tiến Hành (state=%s)! Bật quy trình AUTO FARM KC đến Lv %d! <<<", tostring(qState), targetLvl), true)
            Log("=========================================================================", true)
            SaveOutput()
            if _G.StartFarmKCRoutine then
                _G.StartFarmKCRoutine()
            end
            return true
        end

        if (_G.Bot_QueenBugStateTime - (_G.Bot_LastClaim3103AttemptTime or -10)) >= 2.5 then
            _G.Bot_LastClaim3103AttemptTime = _G.Bot_QueenBugStateTime
            local target3103Id = qTaskId or 3103
            Log("=========================================================================", true)
            Log(string.format(">>> [BƯỚC 4B - BUG BOSS PHÚC LỢI TÂN THỦ]: Ấn hoàn thành NV Boss Phúc Lợi Tân Thủ (ID %s) và kiểm tra tính bug... <<<", tostring(target3103Id)), true)
            Log("=========================================================================", true)
            SaveOutput()

            _G.Bot_AllowClaimTask3103 = true
            pcall(function()
                if _G.networkRequest then
                    if _G.networkRequest.ReqCompleteTask then _G.networkRequest.ReqCompleteTask(target3103Id) end
                    if _G.networkRequest.ReqSubmitTask then _G.networkRequest.ReqSubmitTask(target3103Id) end
                end
                if _G.NetManager and _G.TaskMessage then
                    if _G.TaskMessage.ReqCompleteTask then _G.NetManager.Send(_G.TaskMessage.ReqCompleteTask, { taskId = target3103Id, id = target3103Id }) end
                    if _G.TaskMessage.ReqSubmitTask then _G.NetManager.Send(_G.TaskMessage.ReqSubmitTask, { taskId = target3103Id, id = target3103Id }) end
                end
                if _G.EventManager and _G.Event then
                    if _G.Event.Task_BtnRewardClick then _G.EventManager.Dispatch(_G.Event.Task_BtnRewardClick, target3103Id) end
                    if _G.Event.Task_BtnSubmitClick then _G.EventManager.Dispatch(_G.Event.Task_BtnSubmitClick, target3103Id) end
                end
            end)
            _G.Bot_AllowClaimTask3103 = false
        end
        return true

    elseif _G.Bot_QueenBugState == "PHASE4_START_FARM_KC" then
        if _G.Bot_QueenBugStateTime >= 2.0 and (m3108State == 2 or curLvl >= 100) then
            _G.Bot_QueenBugState = "DONE"
            _G.Mod_FarmKCActive = true
            if _G.UpdateFarmKCBtnUI then pcall(_G.UpdateFarmKCBtnUI) end
            Log("=========================================================================", true)
            Log(string.format(">>> [BƯỚC 5 - BUG NỮ HOÀNG THÀNH CÔNG]: Kích hoạt AUTO FARM KC & Cường hóa liên tục cho đến Lv %d! <<<", targetLvl), true)
            Log("=========================================================================", true)
            SaveOutput()
            if _G.StartFarmKCRoutine then
                _G.StartFarmKCRoutine()
            end
        end
        return true
    end

    return false
end
_G.CheckAndRunQueenBossBug = CheckAndRunQueenBossBug
if false then
    SaveOutput()
end

-- =========================================================================
-- 13. [AUTO NHIỆM VỤ TÂN THỦ - QUÉT CAO TỐC 1s/LẦN & LƯU FLOW TIẾN ĐỘ QUEST]
-- =========================================================================
_G.Bot_QuestFlowHistory = _G.Bot_QuestFlowHistory or {}
_G.Bot_LastTrackedQuestId = _G.Bot_LastTrackedQuestId or 0
_G.Bot_LastTrackedState = _G.Bot_LastTrackedState or 0

local function RecordQuestFlow(task, curLvl)
    if not task then return end
    local taskId = task.taskId or (task.GetId and task:GetId()) or 0
    local state = (task.GetState and task:GetState()) or task.state or 0
    local taskName = (task.GetName and task:GetName()) or ("Task_" .. tostring(taskId))
    local taskDes = (task.GetDes and task:GetDes()) or ""
    local toNpc = (task.GetToNpc and task:GetToNpc()) or 0
    local fromNpc = (task.GetFromNpc and task:GetFromNpc()) or 0

    local goalInfo = ""
    pcall(function()
        local goal = task.GetTaskGola and task:GetTaskGola()
        if goal and goal.goalTbl then
            local g = goal.goalTbl
            local gType = g.type or 0
            local gTarget = g.target or ""
            local gCount = g.count or g.maxCount or 1
            goalInfo = string.format("Type: %s | Target: %s | Cần: %s", tostring(gType), tostring(gTarget), tostring(gCount))
        end
    end)

    if _G.Bot_LastTrackedQuestId ~= taskId or _G.Bot_LastTrackedState ~= state then
        _G.Bot_LastTrackedQuestId = taskId
        _G.Bot_LastTrackedState = state

        local stateStr = (state == 1 and "Có thể nhận (Acceptable)")
                      or (state == 2 and "Đang làm (Accept)")
                      or (state == 3 and "Đã xong/Chờ trả (Completed)")
                      or (state == 4 and "Đã nộp (Submitted)")
                      or tostring(state)

        local entry = {
            taskId = taskId,
            taskName = taskName,
            state = state,
            stateStr = stateStr,
            level = curLvl,
            desc = taskDes,
            goal = goalInfo,
            toNpc = toNpc,
            fromNpc = fromNpc,
            time = os.date("%H:%M:%S")
        }
        table.insert(_G.Bot_QuestFlowHistory, entry)

        Log("-------------------------------------------------------------------------")
        Log(string.format("-> [QUEST FLOW | %s] Nhiệm vụ [%d] \"%s\" | Cấp: %d/110", entry.time, taskId, taskName, curLvl), true)
        Log(string.format("   Trạng thái: %s", stateStr))
        if taskDes and #taskDes > 0 then
            Log(string.format("   Nội dung: %s", tostring(taskDes)))
        end
        if goalInfo and #goalInfo > 0 then
            Log(string.format("   Mục tiêu: %s", tostring(goalInfo)))
        end
        Log("-------------------------------------------------------------------------")
        SaveOutput()
    end
end

-- =========================================================================
-- [CẤU HÌNH NHIỆM VỤ CHUYỂN MAP TÂN THỦ] ("ĐẾN...")
-- =========================================================================
local MAP_TRAVEL_TASKS = {
    [3050] = { name = "Devias", targetMap = 1003, x = 215, y = 45, altMaps = {1003} },
    [3101] = { name = "Dungeon 1", targetMap = 100201, x = 109, y = 247, altMaps = {100201, 1002} },
    [3106] = { name = "Lost Tower", targetMap = 100501, x = 193, y = 30, altMaps = {100501, 1005} },
    [3107] = { name = "Lost Tower Tầng 2", targetMap = 100502, x = 193, y = 30, altMaps = {100502} },
    [3200] = { name = "Atlantis", targetMap = 1008, x = 72, y = 43, altMaps = {1008} },
    [3224] = { name = "Aida", targetMap = 1034, x = 85, y = 8, altMaps = {1034, 103401} },
    [3234] = { name = "Icarus", targetMap = 1011, x = 15, y = 13, altMaps = {1011, 101101} },
    [3244] = { name = "Phế Tích Kanturu", targetMap = 1038, x = 20, y = 217, altMaps = {1038, 103801} },
    [3254] = { name = "Di Chỉ Kanturu", targetMap = 1039, x = 71, y = 106, altMaps = {1039, 103901} },
}
_G.MAP_TRAVEL_TASKS = MAP_TRAVEL_TASKS

-- =========================================================================
-- [BƯỚC 5]: NHẬN THƯ > TRANG BỊ TỐT NHẤT + CHUYỂN CƯỜNG HÓA > THU HỒI RÁC > CƯỜNG HÓA (+15) & HUỲNH THẠCH (+15)
-- =========================================================================
local function StartStep5_MailAndUpgrade(onFinished)
    Log(">>> [BƯỚC 5]: Nhận thư & Nâng cấp trang bị toàn thân <<<", true)
    SaveOutput()

    if AutoClaimNewServerRewards then
        AutoClaimNewServerRewards()
    end

    if AutoClaimDailyWelfare then
        AutoClaimDailyWelfare()
    end

    pcall(function()
        if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailList then
            _G.NetManager.Send(_G.MailMessage.ReqGetMailList, {})
        end
    end)
    Timer.Start(1.2, function()
        pcall(function()
            if _G.NetManager and _G.MailMessage and _G.MailMessage.ReqGetMailItems then
                _G.NetManager.Send(_G.MailMessage.ReqGetMailItems)
            end
        end)
        Timer.Start(1.2, function()
            -- 1. Mặc đồ tốt nhất & Kế thừa thuộc tính cường hóa (Pass 1)
            if AutoEquipBetterItems then AutoEquipBetterItems() end
            DismissBlockers()

            Log("[Trang Bị] : Đang chờ 3s để hoàn tất kế thừa và mặc trang bị tốt nhất...", true)

            -- 2. CHỜ 3 GIÂY, QUÉT LẠI LẦN 2 ĐẢM BẢO ĐỒ XỊN ĐÃ MẶC HẾT
            Timer.Start(3.0, function()
                if AutoEquipBetterItems then AutoEquipBetterItems() end
                DismissBlockers()

                Timer.Start(1.0, function()
                    -- 3. Thu hồi trang bị rác (đồ xịn có CanWearUpFight đã được bảo vệ tuyệt đối không bao giờ bị thu hồi)
                    if AutoRecycleBagItems then AutoRecycleBagItems() end
                    
                    -- 4. Cường hóa toàn thân lên mốc +30 (hoặc tối đa nguyên liệu) & Huỳnh thạch lên +30 (nếu Lv > 60)
                    AutoEvenEnhanceEquipments(30, function()
                        local pMe = _G.RoleManager and _G.RoleManager.me
                        local curLvl = tonumber((pMe and pMe.level) or (pMe and pMe.data and pMe.data.level) or (_G.ViewData and _G.ViewData.meData and _G.ViewData.meData.level) or 1)
                        if curLvl > 60 and AutoEvenUpgradeGems then
                            AutoEvenUpgradeGems(30, function()
                                Log("[Bước 5] : Hoàn tất nâng cấp trang bị toàn thân! -> Chuyển sang Bước 6: Mở rương vàng", true)
                                SaveOutput()
                                if onFinished then onFinished() end
                            end)
                        else
                            Log("[Bước 5] : Hoàn tất nâng cấp trang bị toàn thân! -> Chuyển sang Bước 6: Mở rương vàng", true)
                            SaveOutput()
                            if onFinished then onFinished() end
                        end
                    end)
                end)
            end)
        end)
    end)
end
_G.StartStep5_MailAndUpgrade = StartStep5_MailAndUpgrade

-- =========================================================================
-- [MOD FEATURE]: CẦU NỐI BIẾN CỤC BỘ CHO MODULE PIPELINE CUỐI (TRONG MAIN.LUA)
-- Mô tả: Giữ dung lượng EmmyluaDebug.lua dưới ngưỡng 512KB để tránh lỗi cắt cụt file.
-- =========================================================================
_G._ModFarmEnv = {
    ApplyFovAndSpeed = ApplyFovAndSpeed,
    AutoAddAttributePoints = AutoAddAttributePoints,
    AutoBuyDailyDiamondGiftPacks = AutoBuyDailyDiamondGiftPacks,
    AutoBuyNewServerExpMedicinePack = AutoBuyNewServerExpMedicinePack,
    AutoBuyPotionsIfLow = AutoBuyPotionsIfLow,
    AutoClaimCommunityWelfareAndMail = AutoClaimCommunityWelfareAndMail,
    AutoClaimDailyWelfare = AutoClaimDailyWelfare,
    AutoClaimNewServerRewards = AutoClaimNewServerRewards,
    AutoEquipBetterItems = AutoEquipBetterItems,
    AutoEvenEnhanceEquipments = AutoEvenEnhanceEquipments,
    AutoEvenUpgradeGems = AutoEvenUpgradeGems,
    AutoRecycleBagItems = AutoRecycleBagItems,
    AutoUseExpMedicine = AutoUseExpMedicine,
    AutoUsePrivilegeCard = AutoUsePrivilegeCard,
    Base64Encode = Base64Encode,
    CheckAndRunQueenBossBug = CheckAndRunQueenBossBug,
    ClearAllTaskDataAndState = ClearAllTaskDataAndState,
    CreateRoleAndEnterGame = CreateRoleAndEnterGame,
    DELAY = DELAY,
    DismissBlockers = DismissBlockers,
    ForceLogoutToLogin = ForceLogoutToLogin,
    GetBestMonsterFarmPoint = GetBestMonsterFarmPoint,
    GetCurrentAccount = GetCurrentAccount,
    GetPlayerActualDefense = GetPlayerActualDefense,
    GetPlayerMonsterDefense = GetPlayerActualDefense,
    IsTaskBlockedFromAutoClaim = IsTaskBlockedFromAutoClaim,
    Log = Log,
    MAP_TRAVEL_TASKS = MAP_TRAVEL_TASKS,
    MD5 = MD5,
    RecordQuestFlow = RecordQuestFlow,
    RunAutoGiftcode = RunAutoGiftcode,
    RunPeriodicUpgradeCycle = RunPeriodicUpgradeCycle,
    SaveOutput = SaveOutput,
    SDK_SALT = SDK_SALT,
    SDK_SIGNATURE = SDK_SIGNATURE,
    SelectRoleByIndex = SelectRoleByIndex,
    SolveBranchAndRewardsTasks = SolveBranchAndRewardsTasks,
    StartGlobal30sUpgradePipeline = StartGlobal30sUpgradePipeline,
    StartStep5_MailAndUpgrade = StartStep5_MailAndUpgrade,
    TeleportToBestFarmPoint = TeleportToBestFarmPoint,
    TriggerDungeonSkipWait = TriggerDungeonSkipWait,
    UrlEncode = UrlEncode,
    VacuumAllMapDropItems = VacuumAllMapDropItems,
    XXTEA_Encrypt = XXTEA_Encrypt,
    BindTailCallbacks = function(fnBCDS, fnNewbie, fnConn, fnEnsure, fnLogin)
        CheckAndRunBloodCastleOrDemonPlaza = fnBCDS
        StartNewbieQuestPipeline = fnNewbie
        ConnectToTargetServer = fnConn
        EnsureServerListLoaded = fnEnsure
        StartFullLoginProcess = fnLogin
    end
}
