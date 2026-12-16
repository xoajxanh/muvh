// =========================================================================
// [MOD FEATURE]: MU BOT - LUONG NGAM LAY DU LIEU BOSS (port BossDataService cua client mod)
// Moi nhan vat (phien game) co 1 luong rieng, chu ky theo cai dat cua nhan vat do (FarmSettings.BossRefreshSec, mac dinh 5s):
//   gui bo lenh ReqGetBossMapAndCount + ReqAncientBossInfo 16/17/18 + ReqBossStateByType 1/2/3.
//   3 chu ky lien tiep khong co du lieu moi -> gui them 1 lan cuu. Chuc nang khac (farm...) chi DOC o nho (GameSession.BossCountSnapshot).
// =========================================================================
namespace MuBot;

public sealed class BossDataService
{
    private readonly GameSession _s;
    private readonly FarmSettings _cfg;
    private readonly Action<string> _log;
    private CancellationTokenSource? _cts;

    public BossDataService(GameSession s, FarmSettings cfg, Action<string> log) { _s = s; _cfg = cfg; _log = log; }

    public void Start()
    {
        if (_cts != null) return;
        _cts = new CancellationTokenSource();
        var ct = _cts.Token;
        _ = Task.Run(() => RunAsync(ct));
    }

    public void Stop()
    {
        try { _cts?.Cancel(); } catch { }
        _cts = null;
    }

    private async Task RunAsync(CancellationToken ct)
    {
        var lastCycle = DateTime.MinValue;
        var lastSeen = DateTime.MinValue;
        int misses = 0;
        try
        {
            while (!ct.IsCancellationRequested)
            {
                await Task.Delay(1000, ct);
                try
                {
                    if (!_s.Info.GotMap) continue; // chưa vào map: chưa gửi
                    int interval = Math.Max(1, _cfg.BossRefreshSec); // đọc lại mỗi nhịp: đổi cài đặt có hiệu lực ngay
                    if ((DateTime.UtcNow - lastCycle).TotalSeconds < interval) continue;
                    lastCycle = DateTime.UtcNow;
                    if (_s.BossDataAt == lastSeen) misses++; else misses = 0;
                    lastSeen = _s.BossDataAt;
                    await _s.SendBossDataRequestsAsync(ct);
                    if (misses >= 3)
                    {
                        misses = 0;
                        _log("Dữ liệu boss không đổi 3 chu kỳ — gửi thêm 1 lần cứu.");
                        await _s.SendBossDataRequestsAsync(ct);
                    }
                }
                catch (OperationCanceledException) { throw; }
                catch (Exception ex) { _log("Lỗi lấy dữ liệu boss: " + ex.Message); }
            }
        }
        catch (OperationCanceledException) { }
    }
}
