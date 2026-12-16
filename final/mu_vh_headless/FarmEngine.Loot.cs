// =========================================================================
// [MOD FEATURE]: MU BOT - FARM VANG BUOC 2: HUT DO, TACH DO, THU HOI DO RAC, HUY DA
// Port tu client mod (Mod_StartVipSweepLoop / Mod_ExecuteAutoSmelt / PerformBagRecycle / DestroyStones):
//   - moi 1s: nhat het do roi duoi dat (ReqPickUpMapItem 100311 + ReqPickUpMapItems 100314), sau tele 1.5s thi nghi
//   - moi 3 lan hut: tach do bo + trang suc Trac Viet (EquipDecomposeReq 206017, 4 mon/goi), thu hoi ao/giap/vu khi (ReqItemRecycle 209001)
//   - tu huy Da Cuong Hoa Bo (ReqDestroyItem 203019) 30s/lan, giu lai >= so nguoi dung nhap
// Quy tac "Tach do <= C": SmeltMaxC = 0 -> KHONG tach/thu hoi gi (dung nhan "KHONG TACH/THU HOI DO" cua client); > 0 -> chi
// tach/thu hoi do tu chuyen Cn <= SmeltMaxC. Do da cuong hoa (+cap) hoac da te luyen (tai sinh thuoc tinh) luon duoc giu.
// =========================================================================
using System.Text.Json;

namespace MuBot;

public sealed partial class FarmEngine
{
    private DateTime _stoneAt = DateTime.MinValue;
    private readonly Dictionary<long, DateTime> _smeltSent = new();
    private readonly HashSet<long> _smeltFail = new();
    private readonly Dictionary<long, DateTime> _recycleSent = new();
    private readonly Dictionary<long, DateTime> _stoneSent = new();
    private long _picked;

    // items.json: itemId -> [type, subType, quality, needLevel, suitId, destroy]
    private static Dictionary<string, int[]>? _items;
    private static int[]? ItemCfg(int id)
    {
        _items ??= LoadJson<Dictionary<string, int[]>>("items.json") ?? new();
        return _items.TryGetValue(id.ToString(), out var v) ? v : null;
    }

    private static readonly HashSet<int> StoneIds = new() { 6016010, 6016011 }; // "Đá Cường Hóa Bộ"
    private static readonly HashSet<string> GoldAttrs = new() { "moneyAmountRate", "miracleCoinAdditionRate" }; // "Tỉ lệ Vàng tăng khi diệt quái"

    private readonly Dictionary<long, int> _pickTries = new();

    /// <summary>Hút + tách ngay sau khi boss/quái chết (không còn vòng hút chạy riêng).
    /// boss=true: chờ đồ rơi, hút lặp tối đa 3s đến khi hết đồ; boss=false (quái): chỉ hút nếu có đồ rơi.</summary>
    private async Task LootAsync(bool boss, CancellationToken ct)
    {
        try
        {
            await Task.Delay(boss ? 300 : 200, ct); // đồ rơi về client trễ một nhịp sau khi quái biến mất
            var t0 = DateTime.UtcNow;
            int empty = 0, got = 0;
            while ((DateTime.UtcNow - t0).TotalSeconds < 3 && !ct.IsCancellationRequested)
            {
                var all = _s.GroundSnapshot().Select(g => g.Id).ToList();
                var present = all.ToHashSet();
                foreach (var k in _pickTries.Keys.Where(k => !present.Contains(k)).ToList()) _pickTries.Remove(k);
                var ids = all.Where(i => _pickTries.GetValueOrDefault(i) < 3).ToList();
                if (ids.Count == 0) { if (!boss || ++empty >= 2) break; await Task.Delay(300, ct); continue; }
                empty = 0;
                foreach (var i in ids) _pickTries[i] = _pickTries.GetValueOrDefault(i) + 1;
                await _s.PickUpAsync(ids, ct); _picked += ids.Count; got += ids.Count;
                await Task.Delay(300, ct);
            }
            if (boss || got > 0)
                _log(got > 0 ? $"[Hút] {(boss ? "Boss" : "Quái")} rơi: đã gửi lệnh hút {got} món ({(DateTime.UtcNow - t0).TotalSeconds:0.0}s)"
                             : "[Hút] Boss không có đồ rơi trên đất (hoặc chưa kịp nhận)");
            if (got > 0)
            {
                await Task.Delay(400, ct); // chờ ResBagChange cập nhật túi
                if (boss) await SmeltAsync(ct); // đánh bãi quái: chỉ thu hồi, không tách
                await RecycleAsync(ct);
                await DestroyStonesAsync(ct);
            }
        }
        catch (OperationCanceledException) { throw; }
        catch (Exception ex) { _log("Lỗi hút/tách đồ: " + ex.Message); }
    }

    private static bool IsTvClass(int sub) => (sub >= 1 && sub <= 17) || sub == 24 || sub == 25 || sub == 56 || sub == 57 || sub == 81;
    private static bool IsArmor(int sub) => sub >= 13 && sub <= 17;
    private static bool IsWeapon(int sub) => (sub >= 1 && sub <= 12) || sub == 24 || sub == 25 || sub == 56 || sub == 57 || sub == 81;
    private static bool IsRebirthPart(int sub) =>
        sub == 35 || sub == 38 || sub == 36 || sub == 34 || sub == 37 || (sub >= 113 && sub <= 117)
        || (sub >= 101 && sub <= 112) || sub == 124 || sub == 125 || sub == 156 || sub == 157 || sub == 181;

    private static bool Protected(BagItem b) => b.Intensify > 0 || b.HasRegen;

    /// <summary>Tách đồ Bộ + trang sức Trác Việt (không giữ dòng ngon, chỉ giữ đồ đã cường hóa/tẩy luyện).</summary>
    private async Task SmeltAsync(CancellationToken ct)
    {
        int max = _cfg.SmeltMaxC;
        if (max <= 0 || !_s.BagLoaded) return;
        var now = DateTime.UtcNow;
        var bag = _s.BagSnapshot();
        var present = bag.Select(b => b.Id).ToHashSet();
        foreach (var id in _smeltSent.Keys.ToList()) if (!present.Contains(id)) _smeltSent.Remove(id); // đã tách xong
        var list = new List<long>();
        foreach (var b in bag)
        {
            var c = ItemCfg(b.ItemId);
            if (c == null) continue;
            int type = c[0], sub = c[1], quality = c[2], need = c[3], suit = c[4];
            if (type != 2 && !IsRebirthPart(sub) && !(sub >= 18 && sub <= 22) && sub != 26) continue;
            bool should = false;
            bool tvJewel = sub == 18 || sub == 19 || sub == 26;
            if (sub == 18 || sub == 19 || sub == 20 || sub == 21 || sub == 22 || sub == 26) should = true;
            if (IsRebirthPart(sub) || sub >= 100) should = true;
            if (!IsTvClass(sub) && suit != 0) should = true;
            if (!should) continue;
            int cLv = tvJewel ? quality : need / 400;
            if (cLv > max) continue;
            if (Protected(b)) continue;
            if (_cfg.KeepGold && sub >= 34 && sub <= 38 && b.ExcAttrs.Count > 0 && b.ExcAttrs.All(GoldAttrs.Contains)) continue;
            if (_smeltFail.Contains(b.Id)) continue;
            if (_smeltSent.TryGetValue(b.Id, out var at) && (now - at).TotalSeconds > 4) { _smeltFail.Add(b.Id); continue; } // gửi rồi mà còn trong túi = game từ chối
            list.Add(b.Id);
        }
        if (list.Count == 0) return;
        for (int i = 0; i < list.Count; i += 4)
        {
            var batch = list.Skip(i).Take(4).ToList();
            foreach (var id in batch) _smeltSent.TryAdd(id, now);
            await _s.DecomposeAsync(batch, ct);
        }
        _log($"Đã gửi lệnh tách {list.Count} món trang bị.");
    }

    /// <summary>Thu hồi áo/giáp/vũ khí rác (trừ đồ đã cường hóa/tẩy luyện và đồ từ chuyển lớn hơn giới hạn).</summary>
    private async Task RecycleAsync(CancellationToken ct)
    {
        int max = _cfg.SmeltMaxC;
        if (max <= 0) { _log("[Thu hồi] Bỏ qua: ô 'Tách đồ <= C' đang là 0 (KHÔNG TÁCH/THU HỒI ĐỒ)."); return; }
        if (!_s.BagLoaded) { _log("[Thu hồi] Bỏ qua: chưa nhận được dữ liệu túi đồ từ server."); return; }
        var now = DateTime.UtcNow;
        foreach (var id in _recycleSent.Where(kv => (now - kv.Value).TotalSeconds > 5).Select(kv => kv.Key).ToList()) _recycleSent.Remove(id);
        var map = new List<(long, long)>();
        int seen = 0, prot = 0, tooHigh = 0, sentBefore = 0;
        foreach (var b in _s.BagSnapshot())
        {
            var c = ItemCfg(b.ItemId);
            if (c == null || c[0] != 2) continue;
            int sub = c[1];
            if (!(IsArmor(sub) || IsWeapon(sub))) continue;
            seen++;
            if (Protected(b)) { prot++; continue; }
            bool white = b.ExcAttrs.Count == 0; // trắng không dòng Trác Việt: thu hồi mọi chuyển (như "Đồ Trắng" của client)
            if (!white && c[3] / 400 > max) { tooHigh++; continue; }
            if (_recycleSent.ContainsKey(b.Id)) { sentBefore++; continue; }
            map.Add((b.Id, Math.Max(1, b.Count)));
        }
        if (seen == 0) { _log("[Thu hồi] Túi không có vũ khí/giáp nào để thu hồi."); return; }
        if (map.Count == 0) { _log($"[Thu hồi] Túi có {seen} món vũ khí/giáp nhưng không thu hồi: giữ vì cường hóa/tẩy luyện {prot}, có dòng Trác Việt và chuyển > C{max} {tooHigh}, vừa gửi lệnh {sentBefore}."); return; }
        foreach (var (id, _) in map) _recycleSent[id] = now;
        await _s.RecycleAsync(map, ct);
        _log($"Đã thu hồi {map.Count} món đồ rác (túi có {seen} món vũ khí/giáp; giữ {prot} đã cường hóa, {tooHigh} có dòng & chuyển > C{max}).");
    }

    /// <summary>Hủy Đá Cường Hóa Bộ dư (nguyên chồng, tối đa 999 viên/lần, 30s/lần), giữ lại >= StoneKeep.</summary>
    private async Task DestroyStonesAsync(CancellationToken ct)
    {
        if (!_cfg.StoneAuto || !_s.BagLoaded) return;
        var now = DateTime.UtcNow;
        if ((now - _stoneAt).TotalSeconds < 30) return;
        _stoneAt = now;
        var stacks = new List<(long Id, long Cnt)>();
        long total = 0;
        foreach (var b in _s.BagSnapshot())
        {
            if (!StoneIds.Contains(b.ItemId)) continue;
            var c = ItemCfg(b.ItemId);
            total += Math.Max(1, b.Count);
            if (c == null || c[5] == 0) stacks.Add((b.Id, Math.Max(1, b.Count)));
        }
        long budget = Math.Min(999, total - Math.Max(0, _cfg.StoneKeep));
        long destroyed = 0;
        foreach (var st in stacks.OrderByDescending(x => x.Cnt))
        {
            if (_stoneSent.TryGetValue(st.Id, out var at) && (now - at).TotalSeconds < 5) { budget -= st.Cnt; continue; }
            if (st.Cnt <= budget - destroyed)
            {
                _stoneSent[st.Id] = now;
                await _s.DestroyItemAsync(st.Id, ct);
                destroyed += st.Cnt;
            }
        }
        if (destroyed > 0) _log($"Đã hủy {destroyed} Đá Cường Hóa Bộ.");
    }
}
