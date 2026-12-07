'use client';

import React, { useEffect, useRef, useState } from 'react';
import { Columns3, Check } from 'lucide-react';

// =========================================================================
// [MOD FEATURE]: ẨN / HIỆN CỘT DANH SÁCH TOKEN - LƯU THEO TÀI KHOẢN ĐĂNG NHẬP
// Cột được ẩn bằng CSS theo thứ tự cột (nth-child) nên không phải sửa từng ô của bảng.
// Lưu lên server (User.uiPrefs) + cache localStorage để mở trang hiện ngay.
// =========================================================================

export interface ColumnDef {
  index: number; // thứ tự cột trong bảng, bắt đầu từ 1
  label: string;
}

export function useColumnVisibility(prefKey: string, userId: string | undefined) {
  const [hidden, setHidden] = useState<number[]>([]);
  const cacheKey = userId ? `colprefs:${userId}:${prefKey}` : '';

  useEffect(() => {
    if (!userId) return;
    try {
      const cached = localStorage.getItem(cacheKey);
      if (cached) setHidden(JSON.parse(cached));
    } catch {}
    fetch('/api/auth/prefs')
      .then((r) => (r.ok ? r.json() : null))
      .then((d) => {
        const v = d?.prefs?.[prefKey];
        if (Array.isArray(v)) {
          setHidden(v);
          try {
            localStorage.setItem(cacheKey, JSON.stringify(v));
          } catch {}
        }
      })
      .catch(() => {});
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [userId, prefKey]);

  const save = (next: number[]) => {
    setHidden(next);
    try {
      if (cacheKey) localStorage.setItem(cacheKey, JSON.stringify(next));
    } catch {}
    fetch('/api/auth/prefs', {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ key: prefKey, value: next }),
    }).catch(() => {});
  };

  const toggle = (index: number) => {
    save(hidden.includes(index) ? hidden.filter((i) => i !== index) : [...hidden, index]);
  };

  return { hidden, toggle, reset: () => save([]) };
}

/** Thẻ <style> ẩn các cột của bảng có id = tableId */
export function ColumnHideStyle({ tableId, hidden }: { tableId: string; hidden: number[] }) {
  if (!hidden.length) return null;
  const css = hidden.map((i) => `#${tableId} tr > :nth-child(${i}){display:none}`).join('');
  return <style>{css}</style>;
}

export function ColumnPicker({
  columns,
  hidden,
  onToggle,
  onReset,
}: {
  columns: ColumnDef[];
  hidden: number[];
  onToggle: (index: number) => void;
  onReset: () => void;
}) {
  const [open, setOpen] = useState(false);
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    const onDoc = (e: MouseEvent) => {
      if (ref.current && !ref.current.contains(e.target as Node)) setOpen(false);
    };
    document.addEventListener('mousedown', onDoc);
    return () => document.removeEventListener('mousedown', onDoc);
  }, [open]);

  const shown = columns.length - columns.filter((c) => hidden.includes(c.index)).length;

  return (
    <div className="relative" ref={ref}>
      <button
        type="button"
        onClick={() => setOpen(!open)}
        className="whitespace-nowrap inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-slate-800 hover:bg-slate-700 border border-slate-700 text-slate-200 text-[11px] font-semibold transition"
      >
        <Columns3 className="w-3.5 h-3.5 text-cyan-400" />
        Cột hiển thị ({shown}/{columns.length})
      </button>
      {open && (
        <div className="absolute right-0 mt-2 z-40 w-56 bg-slate-900 border border-slate-700 rounded-xl shadow-2xl p-2 space-y-0.5">
          {columns.map((c) => {
            const visible = !hidden.includes(c.index);
            return (
              <button
                key={c.index}
                type="button"
                onClick={() => onToggle(c.index)}
                className="w-full flex items-center gap-2 px-2.5 py-1.5 rounded-lg text-left text-xs text-slate-200 hover:bg-slate-800 transition"
              >
                <span
                  className={`w-4 h-4 shrink-0 rounded border flex items-center justify-center ${
                    visible ? 'bg-cyan-600 border-cyan-500' : 'border-slate-600'
                  }`}
                >
                  {visible && <Check className="w-3 h-3 text-white" />}
                </span>
                {c.label}
              </button>
            );
          })}
          <div className="pt-1.5 mt-1 border-t border-slate-800">
            <button
              type="button"
              onClick={onReset}
              className="w-full px-2.5 py-1.5 rounded-lg text-[11px] font-semibold text-cyan-300 hover:bg-slate-800 text-left"
            >
              Hiện tất cả cột
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
