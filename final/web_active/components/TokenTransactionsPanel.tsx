'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { Receipt, Plus, Pencil, Trash2, RotateCcw, X, AlertTriangle } from 'lucide-react';

// =========================================================================
// [MOD FEATURE]: BẢNG GIAO DỊCH CỦA TOKEN (CRUD CỨU HỘ DỮ LIỆU)
// Admin + Sale (token mình tạo, kể cả đã hết hạn) được thêm / sửa, sửa được cả ngày thu tiền;
// chỉ Admin được xóa / khôi phục. Mọi thao tác được server ghi log vào token (và token cha nếu là token phụ).
// =========================================================================

interface Props {
  tokenId: string;
  isAdmin: boolean;
  readOnly?: boolean; // Sale + token đã hết hạn / đã xóa
  hideAdd?: boolean; // token phụ: không tự thêm giao dịch, gia hạn theo token cha
  reloadKey?: number; // đổi giá trị để tải lại (VD sau khi gia hạn)
  onChanged?: () => void;
  onToast?: (message: string, type: 'success' | 'error') => void;
}

const DAY_MS = 86400 * 1000;

function toLocalInput(d: Date) {
  return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
}
const fmt = (v: any) => (v ? new Date(v).toLocaleString('vi-VN', { dateStyle: 'short', timeStyle: 'short' }) : '-');
const money = (v: any) => `${Number(v || 0).toLocaleString('vi-VN')} đ`;

const TYPE_LABEL: Record<string, string> = {
  CREATE: 'Tạo mới',
  RENEW: 'Gia hạn',
  MANUAL: 'Thêm tay',
  ADJUST: 'Điều chỉnh',
  OPENING: 'Đầu kỳ',
};

interface FormState {
  id: string | null;
  startAt: string;
  days: string;
  amount: string;
  paidAt: string;
  note: string;
}

export default function TokenTransactionsPanel({ tokenId, isAdmin, readOnly, hideAdd, reloadKey, onChanged, onToast }: Props) {
  const [data, setData] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [form, setForm] = useState<FormState | null>(null);
  const [saving, setSaving] = useState(false);

  const toast = (m: string, t: 'success' | 'error') => (onToast ? onToast(m, t) : alert(m));

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const res = await fetch(`/api/tokens/${tokenId}/transactions`);
      const json = await res.json();
      if (res.ok) setData(json);
    } catch {
      /* bỏ qua */
    } finally {
      setLoading(false);
    }
  }, [tokenId]);

  useEffect(() => {
    load();
  }, [load, reloadKey]);

  const rows: any[] = data?.transactions || [];
  const alive = rows.filter((r) => !r.isDeleted);

  const openAdd = () => {
    const maxEnd = alive.reduce((m: number, r: any) => Math.max(m, new Date(r.endAt).getTime()), 0);
    const start = maxEnd > Date.now() ? new Date(maxEnd) : new Date();
    setForm({ id: null, startAt: toLocalInput(start), days: '30', amount: '', paidAt: toLocalInput(new Date()), note: '' });
  };

  const openEdit = (r: any) => {
    setForm({
      id: r.id,
      startAt: toLocalInput(new Date(r.startAt)),
      days: String(Math.round(Number(r.days) * 1e4) / 1e4),
      amount: String(r.amount ?? 0),
      paidAt: toLocalInput(new Date(r.paidAt)),
      note: r.note || '',
    });
  };

  // Cảnh báo chồng ngày ngay trên form (server vẫn chặn lại lần nữa)
  const d = Number(form?.days);
  const start = form?.startAt ? new Date(form.startAt) : null;
  const end = start && d > 0 ? new Date(start.getTime() + d * DAY_MS) : null;
  const conflict =
    start && end
      ? alive.find(
          (r) =>
            r.id !== form?.id &&
            Math.floor(new Date(r.startAt).getTime() / 60000) < Math.floor(end.getTime() / 60000) &&
            Math.floor(new Date(r.endAt).getTime() / 60000) > Math.floor(start.getTime() / 60000),
        )
      : null;

  const submit = async () => {
    if (!form || !start || !end) return toast('Ngày bắt đầu / số ngày không hợp lệ', 'error');
    if (conflict) return toast(`Bị chồng ngày với giao dịch ${fmt(conflict.startAt)} → ${fmt(conflict.endAt)}`, 'error');
    setSaving(true);
    try {
      const body: any = {
        startAt: start.toISOString(),
        days: d,
        amount: Number(form.amount || 0),
        note: form.note,
      };
      if (form.paidAt) body.paidAt = new Date(form.paidAt).toISOString();
      const url = form.id ? `/api/tokens/${tokenId}/transactions/${form.id}` : `/api/tokens/${tokenId}/transactions`;
      const res = await fetch(url, {
        method: form.id ? 'PUT' : 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body),
      });
      const json = await res.json();
      if (!res.ok) return toast(json.error || 'Lưu giao dịch thất bại', 'error');
      toast(json.message || 'Đã lưu giao dịch', 'success');
      setForm(null);
      await load();
      onChanged?.();
    } catch {
      toast('Lỗi kết nối khi lưu giao dịch', 'error');
    } finally {
      setSaving(false);
    }
  };

  const remove = async (r: any, restore: boolean) => {
    const warn = !restore && r.isActive ? '\n\n⚠️ Đây là giao dịch ĐANG HIỆU LỰC: xóa xong Mod của khách sẽ bị chặn ở lần kiểm tra tới.' : '';
    if (!confirm(`${restore ? 'Khôi phục' : 'Xóa'} giao dịch ${fmt(r.startAt)} → ${fmt(r.endAt)} (${money(r.amount)})?${warn}`)) return;
    try {
      const res = await fetch(`/api/tokens/${tokenId}/transactions/${r.id}${restore ? '?action=restore' : ''}`, { method: 'DELETE' });
      const json = await res.json();
      if (!res.ok) return toast(json.error || 'Thao tác thất bại', 'error');
      toast(json.message || 'Đã cập nhật', 'success');
      await load();
      onChanged?.();
    } catch {
      toast('Lỗi kết nối', 'error');
    }
  };

  const rowState = (r: any) => {
    if (r.isDeleted) return <span className="px-2 py-0.5 rounded-full bg-slate-700/60 text-slate-400">Đã xóa</span>;
    if (r.isActive) return <span className="px-2 py-0.5 rounded-full bg-emerald-500/15 text-emerald-300 border border-emerald-500/30">Đang dùng</span>;
    if (r.isFuture) return <span className="px-2 py-0.5 rounded-full bg-sky-500/15 text-sky-300 border border-sky-500/30">Sắp tới</span>;
    return <span className="px-2 py-0.5 rounded-full bg-slate-800 text-slate-400">Đã qua</span>;
  };

  return (
    <div className="glass-card p-6 rounded-2xl space-y-4">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
          <h3 className="font-bold text-sm uppercase tracking-wider text-emerald-400 flex items-center gap-2">
            <Receipt className="w-4 h-4" /> Giao Dịch / Chu Kỳ Sử Dụng
          </h3>
          <p className="text-xs text-slate-400 mt-0.5">
            Tổng đã thu: <b className="text-emerald-300">{money(data?.totalPaid)}</b> · {alive.length} giao dịch
            {data?.coverageEnd && (
              <>
                {' '}
                · Dùng được tới: <b className="text-slate-200">{fmt(data.coverageEnd)}</b>
              </>
            )}
            {data?.isSubToken && (
              <span className="block text-[11px] text-indigo-300">
                Token phụ: chỉ chạy khi cả giao dịch của token này và của token cha đều còn hạn
                {data.parentCoverageEnd ? ` (token cha tới ${fmt(data.parentCoverageEnd)})` : ' (token cha đang hết hạn)'}.
              </span>
            )}
          </p>
        </div>
        {!readOnly && !hideAdd && (
          <button
            onClick={openAdd}
            className="whitespace-nowrap self-start px-3 py-2 rounded-xl text-xs font-semibold bg-emerald-600/20 hover:bg-emerald-600/30 border border-emerald-500/40 text-emerald-300 flex items-center gap-1.5"
          >
            <Plus className="w-3.5 h-3.5" /> Thêm giao dịch
          </button>
        )}
      </div>

      {form && (
        <div className="p-4 rounded-xl bg-slate-900/80 border border-slate-700 space-y-3">
          <div className="flex items-center justify-between">
            <span className="text-xs font-bold text-amber-300">{form.id ? 'Sửa giao dịch' : 'Thêm giao dịch'}</span>
            <button onClick={() => setForm(null)} className="text-slate-400 hover:text-white">
              <X className="w-4 h-4" />
            </button>
          </div>
          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 text-xs">
            <label className="text-slate-300 space-y-1">
              Ngày bắt đầu
              <input
                type="datetime-local"
                value={form.startAt}
                onChange={(e) => setForm({ ...form, startAt: e.target.value })}
                className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white"
              />
            </label>
            <label className="text-slate-300 space-y-1">
              Số ngày
              <input
                type="number"
                min="0"
                step="any"
                value={form.days}
                onChange={(e) => setForm({ ...form, days: e.target.value })}
                className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white"
              />
            </label>
            <label className="text-slate-300 space-y-1">
              Số tiền (VNĐ)
              <input
                type="number"
                min="0"
                value={form.amount}
                onChange={(e) => setForm({ ...form, amount: e.target.value })}
                className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white"
              />
            </label>
            {(
              <label className="text-slate-300 space-y-1">
                Ngày thu tiền (tính doanh thu)
                <input
                  type="datetime-local"
                  value={form.paidAt}
                  onChange={(e) => setForm({ ...form, paidAt: e.target.value })}
                  className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white"
                />
              </label>
            )}
          </div>
          <label className="text-xs text-slate-300 space-y-1 block">
            Ghi chú
            <input
              type="text"
              value={form.note}
              onChange={(e) => setForm({ ...form, note: e.target.value })}
              className="w-full bg-slate-900 border border-slate-700 rounded-lg px-3 py-2 text-white"
            />
          </label>
          {end && (
            <div className="text-xs text-slate-300">
              Kết thúc: <b className="text-white">{fmt(end)}</b>
            </div>
          )}
          {conflict && (
            <div className="text-xs text-rose-300 bg-rose-500/10 border border-rose-500/30 rounded-lg px-3 py-2 flex items-center gap-2">
              <AlertTriangle className="w-4 h-4 shrink-0" /> Bị trùng / chồng ngày với giao dịch {fmt(conflict.startAt)} → {fmt(conflict.endAt)}. Hãy chọn
              lại ngày.
            </div>
          )}
          <button
            onClick={submit}
            disabled={saving || !!conflict}
            className="px-4 py-2 rounded-lg bg-emerald-600 hover:bg-emerald-500 text-white text-xs font-semibold disabled:opacity-50"
          >
            {saving ? 'Đang lưu...' : 'Lưu giao dịch'}
          </button>
        </div>
      )}

      <div className="overflow-x-auto">
        <table className="w-full text-xs whitespace-nowrap">
          <thead>
            <tr className="text-slate-400 border-b border-slate-800 text-left">
              <th className="py-2 pr-3">Trạng thái</th>
              <th className="py-2 pr-3">Loại</th>
              <th className="py-2 pr-3">Bắt đầu</th>
              <th className="py-2 pr-3">Kết thúc</th>
              <th className="py-2 pr-3 text-right">Số ngày</th>
              <th className="py-2 pr-3 text-right">Số tiền</th>
              <th className="py-2 pr-3">Ngày thu</th>
              <th className="py-2 pr-3">Người lập</th>
              <th className="py-2 pr-3">Ghi chú</th>
              <th className="py-2"></th>
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.id} className={`border-b border-slate-800/60 ${r.isDeleted ? 'opacity-50 line-through' : ''}`}>
                <td className="py-2 pr-3 no-underline">{rowState(r)}</td>
                <td className="py-2 pr-3 text-slate-300">
                  {TYPE_LABEL[r.type] || r.type}
                  {r.parentTxnId && <span className="text-slate-500"> (kèm cha)</span>}
                </td>
                <td className="py-2 pr-3 text-slate-200">{fmt(r.startAt)}</td>
                <td className="py-2 pr-3 text-slate-200">{fmt(r.endAt)}</td>
                <td className="py-2 pr-3 text-right text-slate-300">{Math.round(Number(r.days) * 100) / 100}</td>
                <td className="py-2 pr-3 text-right font-semibold text-emerald-300">{money(r.amount)}</td>
                <td className="py-2 pr-3 text-slate-400">{fmt(r.paidAt)}</td>
                <td className="py-2 pr-3 text-cyan-300">{r.createdBy?.displayName || '-'}</td>
                <td className="py-2 pr-3 text-slate-400 max-w-[220px] truncate" title={r.note || ''}>
                  {r.note || ''}
                </td>
                <td className="py-2 text-right">
                  <div className="flex justify-end gap-1">
                    {!readOnly && !r.isDeleted && (
                      <button onClick={() => openEdit(r)} className="p-1.5 rounded-lg bg-slate-800 hover:bg-slate-700 text-slate-300" title="Sửa">
                        <Pencil className="w-3.5 h-3.5" />
                      </button>
                    )}
                    {data?.canDelete && !r.isDeleted && (
                      <button onClick={() => remove(r, false)} className="p-1.5 rounded-lg bg-rose-500/10 hover:bg-rose-500/20 text-rose-400" title="Xóa">
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    )}
                    {data?.canDelete && r.isDeleted && (
                      <button onClick={() => remove(r, true)} className="p-1.5 rounded-lg bg-sky-500/10 hover:bg-sky-500/20 text-sky-300" title="Khôi phục">
                        <RotateCcw className="w-3.5 h-3.5" />
                      </button>
                    )}
                  </div>
                </td>
              </tr>
            ))}
            {!loading && rows.length === 0 && (
              <tr>
                <td colSpan={10} className="py-6 text-center text-slate-500 italic">
                  Chưa có giao dịch nào
                </td>
              </tr>
            )}
            {loading && rows.length === 0 && (
              <tr>
                <td colSpan={10} className="py-6 text-center text-slate-500">
                  Đang tải...
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
