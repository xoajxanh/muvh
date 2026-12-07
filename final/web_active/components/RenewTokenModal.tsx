'use client';

import React, { useEffect, useState } from 'react';
import { X, RefreshCw, History } from 'lucide-react';

interface Props {
  token: any;
  isAdmin: boolean;
  onClose: () => void;
  onDone: (message: string) => void;
  onError: (message: string) => void;
}

// Chuyển Date -> chuỗi cho <input type="datetime-local"> (giờ local)
function toLocalInput(d: Date) {
  return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
}

export default function RenewTokenModal({ token, isAdmin, onClose, onDone, onError }: Props) {
  // Đang bật 'Hết hạn' giả lập thì mốc gia hạn = hạn thật (ngày bắt đầu kỳ + số ngày)
  const realExpire = token.forceExpired
    ? new Date(new Date(token.periodStartAt ?? token.createdAt).getTime() + Number(token.durationDays) * 86400 * 1000)
    : new Date(token.expireAt);
  const defaultStart = toLocalInput(realExpire);
  const [days, setDays] = useState('30');
  const [amount, setAmount] = useState('');
  const [startAt, setStartAt] = useState(defaultStart);
  const [note, setNote] = useState('');
  const [saving, setSaving] = useState(false);
  const [payments, setPayments] = useState<any[]>([]);

  useEffect(() => {
    fetch(`/api/tokens/${token.id}/renew`)
      .then((r) => r.json())
      .then((d) => setPayments(d.payments || []))
      .catch(() => {});
  }, [token.id]);

  const d = Number(days);
  const newExpire = startAt && d > 0 ? new Date(new Date(startAt).getTime() + d * 86400 * 1000) : null;

  const submit = async () => {
    if (!(d > 0)) return onError('Số ngày gia hạn không hợp lệ');
    setSaving(true);
    try {
      const res = await fetch(`/api/tokens/${token.id}/renew`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          days: d,
          amount: Number(amount || 0),
          startAt: new Date(startAt).toISOString(),
          note,
        }),
      });
      const data = await res.json();
      if (!res.ok) onError(data.error || 'Gia hạn thất bại');
      else onDone(data.message || 'Gia hạn thành công!');
    } catch {
      onError('Lỗi kết nối khi gia hạn');
    } finally {
      setSaving(false);
    }
  };

  const fmt = (v: any) => new Date(v).toLocaleString('vi-VN');

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/60 p-4" onClick={onClose}>
      <div className="glass-card w-full max-w-lg max-h-[90vh] overflow-y-auto p-6 space-y-4" onClick={(e) => e.stopPropagation()}>
        <div className="flex items-center justify-between">
          <h3 className="text-lg font-bold text-white flex items-center gap-2">
            <RefreshCw className="w-5 h-5 text-emerald-400" /> Gia hạn Token
          </h3>
          <button onClick={onClose} className="text-slate-400 hover:text-white">
            <X className="w-5 h-5" />
          </button>
        </div>

        <div className="text-xs text-slate-400">
          {token.customerName || '(Chưa có tên)'} · UID {token.characterUid} · Hạn hiện tại:{' '}
          <span className="text-slate-200 font-semibold">{fmt(token.expireAt)}</span>
        </div>

        <div className="grid grid-cols-2 gap-3">
          <label className="text-xs text-slate-300 space-y-1">
            Số ngày gia hạn
            <input type="number" min="0" step="any" value={days} onChange={(e) => setDays(e.target.value)} className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white" />
          </label>
          <label className="text-xs text-slate-300 space-y-1">
            Số tiền thu (VNĐ)
            <input type="number" min="0" value={amount} onChange={(e) => setAmount(e.target.value)} className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white" />
          </label>
        </div>

        <label className="text-xs text-slate-300 space-y-1 block">
          Ngày bắt đầu gia hạn {isAdmin ? '(mặc định = ngày hết hạn cũ, có thể sửa)' : '(= ngày hết hạn cũ)'}
          <input
            type="datetime-local"
            value={startAt}
            disabled={!isAdmin}
            onChange={(e) => setStartAt(e.target.value)}
            className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white disabled:opacity-60"
          />
        </label>

        <label className="text-xs text-slate-300 space-y-1 block">
          Ghi chú
          <input type="text" value={note} onChange={(e) => setNote(e.target.value)} className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white" />
        </label>

        {newExpire && (
          <div className="text-xs text-emerald-300 bg-emerald-500/10 border border-emerald-500/20 rounded-lg px-3 py-2">
            Hạn mới: <b>{fmt(newExpire)}</b>
          </div>
        )}

        <button
          onClick={submit}
          disabled={saving}
          className="w-full py-2.5 rounded-lg bg-emerald-600 hover:bg-emerald-500 text-white font-semibold disabled:opacity-60"
        >
          {saving ? 'Đang xử lý...' : 'Xác nhận gia hạn'}
        </button>

        {payments.length > 0 && (
          <div className="pt-2 border-t border-slate-700/60">
            <div className="text-xs font-semibold text-slate-300 flex items-center gap-1.5 mb-2">
              <History className="w-3.5 h-3.5" /> Lịch sử thanh toán
            </div>
            <div className="space-y-1 max-h-40 overflow-y-auto">
              {payments.map((p) => (
                <div key={p.id} className="text-[11px] text-slate-400 flex justify-between gap-2">
                  <span>
                    {new Date(p.paidAt).toLocaleDateString('vi-VN')} · {p.type === 'RENEW' ? 'Gia hạn' : 'Tạo mới'} {p.days} ngày
                  </span>
                  <span className="text-slate-200 font-semibold">{Number(p.amount).toLocaleString('vi-VN')} đ</span>
                </div>
              ))}
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
