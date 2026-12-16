// =========================================================================
// [MOD FEATURE]: MU BOT - TCP GAME (khung [Length int32 BE][Id int32 BE][Seq int16 BE][Body protobuf])
// Mo ta: Length gom ca 10 byte header; khong ma hoa, khong nen (theo TCP_PROTOCOL_NOTES cua MU_VUT).
// =========================================================================
using System.Buffers.Binary;
using System.Net.Sockets;

namespace MuBot;

public sealed class GameSocket : IDisposable
{
    private TcpClient? _tcp;
    private NetworkStream? _stream;
    private CancellationTokenSource? _cts;
    private readonly SemaphoreSlim _sendLock = new(1, 1);
    private short _seq;

    public bool Connected => _tcp is { Connected: true } && _stream != null;
    public event Action<int, byte[]>? OnPacket;
    public event Action<string>? OnClosed;

    public async Task ConnectAsync(string host, int port, CancellationToken ct = default)
    {
        Close();
        using var link = CancellationTokenSource.CreateLinkedTokenSource(ct);
        link.CancelAfter(TimeSpan.FromSeconds(15));
        var tcp = new TcpClient { NoDelay = true };
        await tcp.ConnectAsync(host, port, link.Token);
        _tcp = tcp;
        _stream = tcp.GetStream();
        _seq = 0;
        _cts = new CancellationTokenSource();
        var stream = _stream; var token = _cts.Token;
        _ = Task.Run(() => ReceiveLoopAsync(stream, token));
    }

    public async Task SendAsync(int id, byte[]? body = null, CancellationToken ct = default)
    {
        body ??= [];
        await _sendLock.WaitAsync(ct);
        try
        {
            var stream = _stream ?? throw new InvalidOperationException("Chưa kết nối.");
            int length = 10 + body.Length;
            var buf = new byte[length];
            BinaryPrimitives.WriteInt32BigEndian(buf.AsSpan(0, 4), length);
            BinaryPrimitives.WriteInt32BigEndian(buf.AsSpan(4, 4), id);
            BinaryPrimitives.WriteInt16BigEndian(buf.AsSpan(8, 2), _seq++);
            body.CopyTo(buf, 10);
            await stream.WriteAsync(buf, ct);
            await stream.FlushAsync(ct);
        }
        finally { _sendLock.Release(); }
    }

    private async Task ReceiveLoopAsync(NetworkStream stream, CancellationToken ct)
    {
        string reason = "Máy chủ đóng kết nối";
        var head = new byte[10];
        try
        {
            while (!ct.IsCancellationRequested)
            {
                if (!await ReadExactAsync(stream, head, 10, ct)) break;
                int length = BinaryPrimitives.ReadInt32BigEndian(head.AsSpan(0, 4));
                int id = BinaryPrimitives.ReadInt32BigEndian(head.AsSpan(4, 4));
                if (length < 10 || length > 4 * 1024 * 1024) { reason = $"Khung gói sai (length={length})"; break; }
                var body = new byte[length - 10];
                if (body.Length > 0 && !await ReadExactAsync(stream, body, body.Length, ct)) break;
                try { OnPacket?.Invoke(id, body); } catch { }
            }
        }
        catch (OperationCanceledException) { return; }
        catch (Exception ex) { reason = ex.Message; }
        if (!ct.IsCancellationRequested) OnClosed?.Invoke(reason);
    }

    private static async Task<bool> ReadExactAsync(NetworkStream s, byte[] buf, int count, CancellationToken ct)
    {
        int got = 0;
        while (got < count)
        {
            int n = await s.ReadAsync(buf.AsMemory(got, count - got), ct);
            if (n <= 0) return false;
            got += n;
        }
        return true;
    }

    public void Close()
    {
        try { _cts?.Cancel(); } catch { }
        try { _stream?.Close(); } catch { }
        try { _tcp?.Close(); } catch { }
        _cts = null; _stream = null; _tcp = null;
    }

    public void Dispose() => Close();
}
