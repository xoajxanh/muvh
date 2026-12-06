'use client';

import React, { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import Sidebar from '@/components/Sidebar';
import Navbar from '@/components/Navbar';
import Toast from '@/components/Toast';
import { Megaphone, Plus, Edit2, Trash2, X, Power } from 'lucide-react';

// ISO (UTC) -> giá trị cho <input type="datetime-local"> theo giờ máy admin
function toLocalInput(iso: string): string {
  const d = new Date(iso);
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

function fmt(iso: string): string {
  return new Date(iso).toLocaleString('vi-VN', { hour12: false });
}

function statusOf(n: any): { label: string; cls: string } {
  const now = Date.now();
  if (!n.isActive) return { label: 'ĐÃ TẮT', cls: 'bg-slate-500/10 text-slate-400 border-slate-500/20' };
  if (now < new Date(n.startAt).getTime()) return { label: 'CHƯA TỚI GIỜ', cls: 'bg-amber-500/10 text-amber-400 border-amber-500/20' };
  if (now > new Date(n.endAt).getTime()) return { label: 'ĐÃ HẾT HẠN', cls: 'bg-rose-500/10 text-rose-400 border-rose-500/20' };
  return { label: 'ĐANG HIỆU LỰC', cls: 'bg-emerald-500/10 text-emerald-400 border-emerald-500/20' };
}

export default function NotificationsPage() {
  const router = useRouter();
  const [user, setUser] = useState<any>(null);
  const [items, setItems] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [toast, setToast] = useState<{ message: string; type: 'success' | 'error' } | null>(null);

  const [showModal, setShowModal] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [content, setContent] = useState('');
  const [startAt, setStartAt] = useState('');
  const [endAt, setEndAt] = useState('');
  const [isActive, setIsActive] = useState(true);
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    fetch('/api/auth/me')
      .then((res) => {
        if (!res.ok) {
          router.push('/login');
          return null;
        }
        return res.json();
      })
      .then((resData) => {
        if (resData?.user) {
          if (resData.user.role !== 'ADMIN') {
            router.push('/dashboard');
            return;
          }
          setUser(resData.user);
          loadItems();
        }
      })
      .catch(() => router.push('/login'));
  }, [router]);

  const loadItems = async () => {
    setLoading(true);
    try {
      const res = await fetch('/api/notifications');
      if (res.ok) {
        const json = await res.json();
        setItems(json.notifications || []);
      }
    } catch (e) {
      console.error(e);
    } finally {
      setLoading(false);
    }
  };

  const openModal = (n?: any) => {
    if (n) {
      setEditingId(n.id);
      setContent(n.content);
      setStartAt(toLocalInput(n.startAt));
      setEndAt(toLocalInput(n.endAt));
      setIsActive(Boolean(n.isActive));
    } else {
      const now = new Date();
      const end = new Date(now.getTime() + 24 * 3600 * 1000);
      setEditingId(null);
      setContent('');
      setStartAt(toLocalInput(now.toISOString()));
      setEndAt(toLocalInput(end.toISOString()));
      setIsActive(true);
    }
    setShowModal(true);
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    setSubmitting(true);
    try {
      const payload = {
        content: content.trim(),
        startAt: new Date(startAt).toISOString(),
        endAt: new Date(endAt).toISOString(),
        isActive,
      };
      const url = editingId ? `/api/notifications/${editingId}` : '/api/notifications';
      const res = await fetch(url, {
        method: editingId ? 'PUT' : 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error || 'Lỗi khi lưu thông báo');
      setToast({ message: 'Lưu thông báo thành công!', type: 'success' });
      setShowModal(false);
      loadItems();
    } catch (err: any) {
      setToast({ message: err.message || 'Lỗi hệ thống', type: 'error' });
    } finally {
      setSubmitting(false);
    }
  };

  const handleToggle = async (n: any) => {
    try {
      const res = await fetch(`/api/notifications/${n.id}`, {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ isActive: !n.isActive }),
      });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error || 'Không thể đổi trạng thái');
      loadItems();
    } catch (err: any) {
      setToast({ message: err.message || 'Lỗi hệ thống', type: 'error' });
    }
  };

  const handleDelete = async (n: any) => {
    if (!confirm('Bạn có chắc muốn xóa thông báo này?')) return;
    try {
      const res = await fetch(`/api/notifications/${n.id}`, { method: 'DELETE' });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error || 'Không thể xóa');
      setToast({ message: 'Đã xóa thông báo', type: 'success' });
      loadItems();
    } catch (err: any) {
      setToast({ message: err.message || 'Lỗi khi xóa', type: 'error' });
    }
  };

  if (!user) {
    return (
      <div className="min-h-screen bg-[#0b0f19] flex items-center justify-center">
        <div className="w-8 h-8 border-4 border-cyan-500/20 border-t-cyan-500 rounded-full animate-spin"></div>
      </div>
    );
  }

  return (
    <div className="flex h-[100dvh] overflow-hidden bg-[#0b0f19]">
      <Sidebar userRole={user.role} />

      <div className="flex-1 flex flex-col min-w-0 min-h-0">
        <Navbar user={user} />

        <main className="p-6 md:p-8 space-y-6 flex-1 overflow-y-auto">
          {toast && <Toast message={toast.message} type={toast.type} onClose={() => setToast(null)} />}

          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
              <h1 className="text-2xl font-bold text-white flex items-center gap-2">
                Thông Báo Toàn Hệ Thống
                <Megaphone className="w-5 h-5 text-amber-400" />
              </h1>
              <p className="text-xs text-slate-400 mt-1">
                Mod sẽ nhận thông báo đang hiệu lực mỗi lần kiểm tra token và hiện chữ vàng giữa màn hình. Nếu nhiều thông báo cùng hiệu lực, chỉ gửi cái bắt đầu muộn nhất.
              </p>
            </div>

            <button
              onClick={() => openModal()}
              className="px-5 py-2.5 gradient-button text-white text-sm font-semibold rounded-xl shadow-lg shadow-cyan-500/20 flex items-center gap-2 self-start sm:self-auto hover:scale-105 transition"
            >
              <Plus className="w-4 h-4" />
              THÊM THÔNG BÁO
            </button>
          </div>

          <div className="glass-card p-6 rounded-2xl">
            {loading ? (
              <div className="py-12 text-center text-slate-400 text-xs">Đang tải danh sách thông báo...</div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full text-left text-xs text-slate-300">
                  <thead className="bg-slate-900/80 uppercase text-slate-400 border-b border-slate-800 text-[11px]">
                    <tr>
                      <th className="py-3.5 px-4">Nội Dung</th>
                      <th className="py-3.5 px-4">Bắt Đầu</th>
                      <th className="py-3.5 px-4">Kết Thúc</th>
                      <th className="py-3.5 px-4">Trạng Thái</th>
                      <th className="py-3.5 px-4 text-right">Thao Tác</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-800/60">
                    {items.map((n) => {
                      const st = statusOf(n);
                      return (
                        <tr key={n.id} className="hover:bg-slate-800/30 transition">
                          <td className="py-3.5 px-4 text-amber-300 font-semibold max-w-md whitespace-pre-wrap break-words">{n.content}</td>
                          <td className="py-3.5 px-4 text-slate-400 whitespace-nowrap">{fmt(n.startAt)}</td>
                          <td className="py-3.5 px-4 text-slate-400 whitespace-nowrap">{fmt(n.endAt)}</td>
                          <td className="py-3.5 px-4">
                            <span className={`whitespace-nowrap px-2.5 py-0.5 rounded-full text-[10px] font-bold border ${st.cls}`}>{st.label}</span>
                          </td>
                          <td className="py-3.5 px-4 text-right space-x-1 whitespace-nowrap">
                            <button
                              onClick={() => handleToggle(n)}
                              className={`p-1.5 rounded-lg transition ${n.isActive ? 'bg-emerald-500/10 hover:bg-emerald-500/20 text-emerald-400' : 'bg-slate-800 hover:bg-slate-700 text-slate-400'}`}
                              title={n.isActive ? 'Đang bật - bấm để tắt' : 'Đang tắt - bấm để bật'}
                            >
                              <Power className="w-3.5 h-3.5" />
                            </button>
                            <button
                              onClick={() => openModal(n)}
                              className="p-1.5 bg-slate-800 hover:bg-slate-700 text-slate-300 rounded-lg transition"
                              title="Sửa thông báo"
                            >
                              <Edit2 className="w-3.5 h-3.5" />
                            </button>
                            <button
                              onClick={() => handleDelete(n)}
                              className="p-1.5 bg-rose-500/10 hover:bg-rose-500/20 text-rose-400 rounded-lg transition"
                              title="Xóa thông báo"
                            >
                              <Trash2 className="w-3.5 h-3.5" />
                            </button>
                          </td>
                        </tr>
                      );
                    })}

                    {items.length === 0 && (
                      <tr>
                        <td colSpan={5} className="py-8 text-center text-slate-500 italic">
                          Chưa có thông báo nào
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
              </div>
            )}
          </div>

          {showModal && (
            <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/75 backdrop-blur-sm">
              <div className="glass-card w-full max-w-lg p-6 rounded-2xl space-y-4 border border-slate-800 relative">
                <button onClick={() => setShowModal(false)} className="absolute top-4 right-4 p-1 text-slate-400 hover:text-white">
                  <X className="w-5 h-5" />
                </button>

                <h3 className="font-bold text-slate-100 text-base">{editingId ? 'Cập Nhật Thông Báo' : 'Thêm Thông Báo Mới'}</h3>

                <form onSubmit={handleSave} className="space-y-4 text-xs">
                  <div>
                    <label className="block font-semibold text-slate-300 mb-1">Nội dung</label>
                    <textarea
                      value={content}
                      onChange={(e) => setContent(e.target.value)}
                      rows={3}
                      placeholder="Xin chào các bạn"
                      className="w-full p-2.5 bg-slate-900 border border-slate-800 rounded-xl text-amber-300"
                      required
                    />
                  </div>

                  <div className="grid grid-cols-2 gap-3">
                    <div>
                      <label className="block font-semibold text-slate-300 mb-1">Bắt đầu</label>
                      <input
                        type="datetime-local"
                        value={startAt}
                        onChange={(e) => setStartAt(e.target.value)}
                        className="w-full p-2.5 bg-slate-900 border border-slate-800 rounded-xl text-slate-100"
                        required
                      />
                    </div>
                    <div>
                      <label className="block font-semibold text-slate-300 mb-1">Kết thúc</label>
                      <input
                        type="datetime-local"
                        value={endAt}
                        onChange={(e) => setEndAt(e.target.value)}
                        className="w-full p-2.5 bg-slate-900 border border-slate-800 rounded-xl text-slate-100"
                        required
                      />
                    </div>
                  </div>

                  <label className="flex items-center gap-2 text-slate-300 font-semibold cursor-pointer">
                    <input type="checkbox" checked={isActive} onChange={(e) => setIsActive(e.target.checked)} />
                    Kích hoạt (Active)
                  </label>

                  <button type="submit" disabled={submitting} className="w-full py-3 gradient-button text-white font-bold rounded-xl shadow-lg text-xs mt-2">
                    {submitting ? 'Đang lưu...' : 'LƯU THÔNG BÁO'}
                  </button>
                </form>
              </div>
            </div>
          )}
        </main>
      </div>
    </div>
  );
}
