'use client';

import React, { useEffect, useMemo, useState } from 'react';
import { X, RefreshCw, AlertTriangle } from 'lucide-react';

// =========================================================================
// [MOD FEATURE]: FORM GIA HẠN THEO GIAO DỊCH
// - Token chính: ngày bắt đầu (mặc định = ngày kết thúc xa nhất, đã qua thì = bây giờ), số ngày, số tiền, ghi chú.
// - Từng token phụ: tick để gia hạn kèm; mặc định theo ngày / số ngày của token chính, giá = giá token phụ.
//   Sửa tay 1 dòng thì dòng đó không tự chạy theo token chính nữa (ngoại lệ).
// - Cảnh báo chồng ngày ngay trên form; server chặn lại lần nữa.
// =========================================================================

interface Props {
  token: any;
  isAdmin: boolean;
  onClose: () => void;
  onDone: (message: string) => void;
  onError: (message: string) => void;
}

const DAY_MS = 86400 * 1000;

function toLocalInput(d: Date) {
  return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
}
const fmt = (v: any) => (v ? new Date(v).toLocaleString('vi-VN', { dateStyle: 'short', timeStyle: 'short' }) : '-');

interface Row {
  tokenId: string;
  label: string;
  sub: string;
  isTest: boolean;
  include: boolean;
  followMain: boolean;
  startAt: string;
  days: string;
  amount: string;
  note: string;
  txns: { id: string; startAt: string; endAt: string }[];
  maxEnd: string | null;
}

function overlapOf(row: Row) {
  const d = Number(row.days);
  if (!row.startAt || !(d > 0)) return null;
  // So sánh theo phút (giây coi như 00), bắt đầu = kết thúc cũ thì không tính là chồng
  const fl = (ms: number) => Math.floor(ms / 60000) * 60000;
  const s = fl(new Date(row.startAt).getTime());
  const e = fl(new Date(row.startAt).getTime() + d * DAY_MS);
  return row.txns.find((t) => fl(new Date(t.startAt).getTime()) < e && fl(new Date(t.endAt).getTime()) > s) || null;
}

const inputCls = 'w-full bg-slate-900 border border-slate-700 rounded-lg px-2.5 py-2 text-white text-xs';

export default function RenewTokenModal({ token, isAdmin, onClose, onDone, onError }: Props) {
  const [loading, setLoading] = useState(true);
  const [rows, setRows] = useState<Row[]>([]);
  const [saving, setSaving] = useState(false);
  const [paidAt, setPaidAt] = useState(toLocalInput(new Date()));

  useEffect(() => {
    fetch(`/api/tokens/${token.id}/renew`)
      .then(async (r) => {
        const d = await r.json();
        if (!r.ok) throw new Error(d.error || 'Không tải được dữ liệu gia hạn');
        return d;
      })
      .then((d) => {
        const m = d.main;
        const mainStart = toLocalInput(new Date(m.defaultStartAt));
        const mainDays = String(m.defaultDays || 30);
        const main: Row = {
          tokenId: m.id,
          label: m.customerName || '(Chưa có tên)',
          sub: `UID ${m.characterUid}`,
          isTest: m.isTest,
          include: true,
          followMain: false,
          startAt: mainStart,
          days: mainDays,
          amount: m.isTest ? '0' : String(m.price || ''),
          note: '',
          txns: m.txns,
          maxEnd: m.maxEnd,
        };
        const kids: Row[] = (d.children || []).map((c: any) => ({
          tokenId: c.id,
          label: c.customerName || '(Token phụ)',
          sub: c.deviceSnMd5 !== m.deviceSnMd5 ? `Máy phụ ${String(c.deviceSnMd5).slice(0, 10)}…` : `NV phụ UID ${c.characterUid}`,
          isTest: c.isTest,
          include: true,
          followMain: true,
          startAt: mainStart,
          days: mainDays,
          amount: c.isTest ? '0' : String(c.price || ''),
          note: '',
          txns: c.txns,
          maxEnd: c.maxEnd,
        }));
        setRows([main, ...kids]);
      })
      .catch((e) => onError(e.message || 'Lỗi tải dữ liệu'))
      .finally(() => setLoading(false));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [token.id]);

  const update = (i: number, patch: Partial<Row>) => {
    setRows((prev) => {
      const next = prev.map((r, idx) => (idx === i ? { ...r, ...patch } : r));
      if (i === 0 && (patch.startAt !== undefined || patch.days !== undefined)) {
        // Token phụ đang "theo token chính" thì chạy theo ngày / số ngày mới
        for (let k = 1; k < next.length; k++) {
          if (next[k].followMain) next[k] = { ...next[k], startAt: next[0].startAt, days: next[0].days };
        }
      }
      return next;
    });
  };

  const conflicts = useMemo(() => rows.map((r) => (r.include ? overlapOf(r) : null)), [rows]);
  const hasConflict = conflicts.some(Boolean);
  const total = rows.filter((r) => r.include).reduce((s, r) => s + (Number(r.amount) || 0), 0);

  const submit = async () => {
    for (const r of rows) {
      if (!r.include) continue;
      if (!r.startAt || !(Number(r.days) > 0)) return onError(`${r.label}: ngày bắt đầu / số ngày không hợp lệ`);
    }
    if (hasConflict) return onError('Có dòng bị trùng / chồng ngày, hãy chọn lại ngày bắt đầu');
    setSaving(true);
    try {
      const items = rows
        .filter((r) => r.include)
        .map((r) => ({
          tokenId: r.tokenId,
          startAt: new Date(r.startAt).toISOString(),
          days: Number(r.days),
          amount: Number(r.amount || 0),
          note: r.note,
          paidAt: paidAt ? new Date(paidAt).toISOString() : undefined,
        }));
      const res = await fetch(`/api/tokens/${token.id}/renew`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ items }),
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

  const renderRow = (r: Row, i: number) => {
    const d = Number(r.days);
    const end = r.startAt && d > 0 ? new Date(new Date(r.startAt).getTime() + d * DAY_MS) : null;
    const conflict = conflicts[i];
    const isMain = i === 0;
    return (
      <div
        key={r.tokenId}
        className={`p-3 rounded-xl border space-y-2 ${
          isMain ? 'bg-emerald-500/5 border-emerald-500/30' : r.include ? 'bg-slate-900/70 border-slate-700' : 'bg-slate-900/30 border-slate-800 opacity-60'
        }`}
      >
        <div className="flex items-center justify-between gap-2">
          <div className="min-w-0">
            <div className="text-xs font-bold text-white truncate">
              {isMain ? 'Token chính: ' : ''}
              {r.label} {r.isTest && <span className="text-purple-300">[TEST]</span>}
            </div>
            <div className="text-[11px] text-slate-400 truncate">
              {r.sub} · Hết hạn xa nhất: {fmt(r.maxEnd)}
            </div>
          </div>
          {!isMain && (
            <label className="flex items-center gap-1.5 text-xs text-slate-300 shrink-0 cursor-pointer">
              <input type="checkbox" checked={r.include} onChange={(e) => update(i, { include: e.target.checked })} />
              Gia hạn kèm
            </label>
          )}
        </div>

        {r.include && (
          <>
            <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
              <label className="text-[11px] text-slate-400 space-y-1 col-span-2">
                Ngày bắt đầu
                <input
                  type="datetime-local"
                  value={r.startAt}
                  onChange={(e) => update(i, { startAt: e.target.value, followMain: false })}
                  className={inputCls}
                />
              </label>
              <label className="text-[11px] text-slate-400 space-y-1">
                Số ngày
                <input
                  type="number"
                  min="0"
                  step="any"
                  value={r.days}
                  onChange={(e) => update(i, { days: e.target.value, followMain: false })}
                  className={inputCls}
                />
              </label>
              <label className="text-[11px] text-slate-400 space-y-1">
                Số tiền (VNĐ)
                <input
                  type="number"
                  min="0"
                  value={r.amount}
                  disabled={r.isTest}
                  onChange={(e) => update(i, { amount: e.target.value })}
                  className={`${inputCls} disabled:opacity-50`}
                />
              </label>
            </div>
            <input type="text" placeholder="Ghi chú" value={r.note} onChange={(e) => update(i, { note: e.target.value })} className={inputCls} />
            <div className="flex flex-wrap items-center justify-between gap-2 text-[11px]">
              <span className="text-slate-300">
                Kết thúc: <b className="text-emerald-300">{fmt(end)}</b>
              </span>
              {!isMain && !r.followMain && (
                <button
                  type="button"
                  onClick={() => setRows((prev) => prev.map((x, k) => (k === i ? { ...x, followMain: true, startAt: prev[0].startAt, days: prev[0].days } : x)))}
                  className="text-sky-300 hover:underline"
                >
                  Lấy lại ngày theo token chính
                </button>
              )}
            </div>
            {conflict && (
              <div className="text-[11px] text-rose-300 bg-rose-500/10 border border-rose-500/30 rounded-lg px-2.5 py-1.5 flex items-center gap-1.5">
                <AlertTriangle className="w-3.5 h-3.5 shrink-0" /> Trùng / chồng ngày với giao dịch {fmt(conflict.startAt)} → {fmt(conflict.endAt)}
              </div>
            )}
          </>
        )}
      </div>
    );
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/60 p-4" onClick={onClose}>
      <div className="glass-card w-full max-w-2xl max-h-[90vh] overflow-y-auto p-5 sm:p-6 space-y-4" onClick={(e) => e.stopPropagation()}>
        <div className="flex items-center justify-between">
          <h3 className="text-lg font-bold text-white flex items-center gap-2">
            <RefreshCw className="w-5 h-5 text-emerald-400" /> Gia hạn Token
          </h3>
          <button onClick={onClose} className="text-slate-400 hover:text-white">
            <X className="w-5 h-5" />
          </button>
        </div>

        {loading ? (
          <div className="text-center text-slate-400 text-sm py-8">Đang tải...</div>
        ) : (
          <>
            <div className="space-y-3">{rows.map(renderRow)}</div>

            <label className="text-xs text-slate-300 space-y-1 block">
              Ngày thu tiền (tính doanh thu tháng đó, áp dụng cho tất cả dòng)
              <input type="datetime-local" value={paidAt} onChange={(e) => setPaidAt(e.target.value)} className={inputCls} />
            </label>

            <div className="text-xs text-slate-300 flex justify-between">
              <span>
                Gia hạn {rows.filter((r) => r.include).length} token
                {!isAdmin && <span className="text-slate-500"> · Mọi thao tác được ghi log cho Admin</span>}
              </span>
              <span>
                Tổng thu: <b className="text-emerald-300">{total.toLocaleString('vi-VN')} đ</b>
              </span>
            </div>

            <button
              onClick={submit}
              disabled={saving || hasConflict || rows.length === 0}
              className="w-full py-2.5 rounded-lg bg-emerald-600 hover:bg-emerald-500 text-white font-semibold disabled:opacity-60"
            >
              {saving ? 'Đang xử lý...' : 'Xác nhận gia hạn'}
            </button>
          </>
        )}
      </div>
    </div>
  );
}
