'use client';

import React, { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import Sidebar from '@/components/Sidebar';
import Navbar from '@/components/Navbar';
import Toast from '@/components/Toast';
import RenewTokenModal from '@/components/RenewTokenModal';
import { ColumnPicker, ColumnHideStyle, useColumnVisibility } from '@/components/ColumnPicker';
import Link from 'next/link';
import {
  Key,
  PlusCircle,
  Search,
  Copy,
  Trash2,
  ExternalLink,
  CheckCircle2,
  AlertTriangle,
  Clock,
  RotateCcw,
  Ban,
  ChevronLeft,
  ChevronRight,
  Link2,
  GitFork,
  Users,
  Smartphone,
  RefreshCw,
} from 'lucide-react';

// =========================================================================
// [MOD FEATURE]: NHÃN TRẠNG THÁI THEO GIAO DỊCH (txnStatus do API tính)
// =========================================================================
function txnStatusBadge(tok: any, now: Date, threeDaysLater: Date) {
  const st: string =
    tok.txnStatus ||
    (new Date(tok.expireAt) < now ? 'EXPIRED' : new Date(tok.expireAt) <= threeDaysLater ? 'EXPIRING_SOON' : 'ACTIVE');
  if (st === 'EXPIRED' || st === 'FORCE_EXPIRED') {
    return (
      <span className="whitespace-nowrap px-2.5 py-1 rounded-full text-[10px] font-bold bg-rose-500/10 text-rose-400 border border-rose-500/20 flex items-center gap-1 w-max">
        <Clock className="w-3 h-3" /> {st === 'FORCE_EXPIRED' ? 'HẾT HẠN (ÉP)' : 'HẾT HẠN'}
      </span>
    );
  }
  if (st === 'PENDING') {
    return (
      <span className="whitespace-nowrap px-2.5 py-1 rounded-full text-[10px] font-bold bg-sky-500/10 text-sky-300 border border-sky-500/30 flex items-center gap-1 w-max">
        <Clock className="w-3 h-3" /> CHỜ KỲ MỚI
      </span>
    );
  }
  if (st === 'EXPIRING_SOON') {
    return (
      <span className="whitespace-nowrap px-2.5 py-1 rounded-full text-[10px] font-bold bg-amber-500/10 text-amber-400 border border-amber-500/20 flex items-center gap-1 w-max animate-pulse">
        <AlertTriangle className="w-3 h-3" /> SẮP HẾT HẠN
      </span>
    );
  }
  return (
    <span className="whitespace-nowrap px-2.5 py-1 rounded-full text-[10px] font-bold bg-emerald-500/10 text-emerald-400 border border-emerald-500/20 flex items-center gap-1 w-max">
      <CheckCircle2 className="w-3 h-3" /> HOẠT ĐỘNG
    </span>
  );
}

export default function TokensPage() {
  const router = useRouter();
  const [user, setUser] = useState<any>(null);
  // Ẩn/hiện cột (lưu theo tài khoản)
  const colVis = useColumnVisibility('tokens.customer.hiddenCols', user?.id);
  const TOKEN_COLUMNS = [
    { index: 1, label: 'Trạng Thái' },
    { index: 2, label: 'Khách Hàng' },
    { index: 3, label: 'Mã Thiết Bị (MD5)' },
    { index: 4, label: 'UID Nhân Vật' },
    { index: 5, label: 'Gói VIP / Loại' },
    { index: 6, label: 'Hạn Sử Dụng' },
    { index: 7, label: 'Online Gần Nhất' },
    { index: 8, label: 'Giá Tiền' },
    { index: 9, label: 'Người Tạo' },
  ];
  const [renewToken, setRenewToken] = useState<any>(null);
  const [tokens, setTokens] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('ACTIVE');
  const [createdByFilter, setCreatedByFilter] = useState('ALL');
  const [usersList, setUsersList] = useState<any[]>([]);
  const [toast, setToast] = useState<{ message: string; type: 'success' | 'error' } | null>(null);

  // Pagination State
  const [page, setPage] = useState(1);
  const [limit, setLimit] = useState(20); // 20, 50, 100
  const [pagination, setPagination] = useState({ page: 1, limit: 20, total: 0, totalPages: 1 });

  useEffect(() => {
    const urlParams = typeof window !== 'undefined' ? new URLSearchParams(window.location.search) : null;
    const initialCreatedBy = urlParams?.get('createdBy') || 'ALL';
    setCreatedByFilter(initialCreatedBy);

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
          setUser(resData.user);
          if (resData.user.role === 'ADMIN') {
            fetch('/api/users')
              .then((r) => r.json())
              .then((uData) => {
                if (uData?.users) setUsersList(uData.users);
              })
              .catch(console.error);
          }
          fetchTokens(search, statusFilter, initialCreatedBy, 1, limit);
        }
      })
      .catch(() => router.push('/login'));
  }, [router]);

  // =========================================================================
  // [MOD FEATURE]: PHÂN QUYỀN TRUY VẤN VÀ LỌC TOKEN THEO SALE
  // =========================================================================
  const fetchTokens = async (
    searchQuery: string,
    status: string,
    createdBy = createdByFilter,
    currentPage = page,
    currentLimit = limit
  ) => {
    setLoading(true);
    try {
      let url = `/api/tokens?search=${encodeURIComponent(searchQuery)}&status=${status}&page=${currentPage}&limit=${currentLimit}`;
      if (createdBy && createdBy !== 'ALL') {
        url += `&createdBy=${encodeURIComponent(createdBy)}`;
      }
      const res = await fetch(url);
      if (res.ok) {
        const json = await res.json();
        setTokens(json.tokens || []);
        if (json.pagination) {
          setPagination(json.pagination);
          setPage(json.pagination.page);
        }
      }
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  const handleSearchSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setPage(1);
    fetchTokens(search, statusFilter, createdByFilter, 1, limit);
  };

  const handleStatusChange = (newStatus: string) => {
    setStatusFilter(newStatus);
    setPage(1);
    fetchTokens(search, newStatus, createdByFilter, 1, limit);
  };

  const handleCreatedByChange = (newCreatedBy: string) => {
    setCreatedByFilter(newCreatedBy);
    setPage(1);
    fetchTokens(search, statusFilter, newCreatedBy, 1, limit);
  };

  const handleLimitChange = (newLimit: number) => {
    setLimit(newLimit);
    setPage(1);
    fetchTokens(search, statusFilter, createdByFilter, 1, newLimit);
  };

  const handlePageChange = (newPage: number) => {
    if (newPage < 1 || newPage > pagination.totalPages) return;
    setPage(newPage);
    fetchTokens(search, statusFilter, createdByFilter, newPage, limit);
  };

  const handleCopyText = (text: string, label: string) => {
    navigator.clipboard.writeText(text);
    setToast({ message: `Đã copy ${label} vào Clipboard!`, type: 'success' });
  };

  const handleDeleteToken = async (id: string, sn: string, isHardDelete = false) => {
    const isSale = user.role === 'SALE';
    const confirmMsg = isSale
      ? `Bạn có chắc chắn muốn xóa Token của thiết bị [${sn}]?\n\nHành động này sẽ HỦY KÍCH HOẠT Token và ghi lại nhật ký cho Admin kiểm tra.`
      : isHardDelete
      ? `[CẢNH BÁO ADMIN] Bạn có chắc muốn XÓA VĨNH VIỄN Token của thiết bị [${sn}] khỏi cơ sở dữ liệu?`
      : `Bạn có chắc chắn muốn xóa (Soft Delete) Token của thiết bị [${sn}]?`;

    if (!confirm(confirmMsg)) return;

    try {
      const url = isHardDelete ? `/api/tokens/${id}?hard=true` : `/api/tokens/${id}`;
      const res = await fetch(url, { method: 'DELETE' });
      const json = await res.json();

      if (!res.ok) {
        setToast({ message: json.error || 'Lỗi khi xóa Token', type: 'error' });
        return;
      }

      setToast({ message: json.message || 'Xóa Token thành công!', type: 'success' });
      fetchTokens(search, statusFilter, createdByFilter, page, limit);
    } catch (e: any) {
      setToast({ message: e.message || 'Có lỗi xảy ra', type: 'error' });
    }
  };

  const handleRestoreToken = async (id: string, sn: string) => {
    if (!confirm(`[ADMIN] Bạn có chắc muốn KHÔI PHỤC lại Token của thiết bị [${sn}]?`)) return;

    try {
      const res = await fetch(`/api/tokens/${id}`, {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ action: 'RESTORE' }),
      });
      const json = await res.json();

      if (!res.ok) {
        setToast({ message: json.error || 'Lỗi khi khôi phục Token', type: 'error' });
        return;
      }

      setToast({ message: 'Đã khôi phục Token thành công!', type: 'success' });
      fetchTokens(search, statusFilter, createdByFilter, page, limit);
    } catch (e: any) {
      setToast({ message: e.message || 'Có lỗi xảy ra', type: 'error' });
    }
  };

  if (!user) {
    return (
      <div className="min-h-screen bg-[#0b0f19] flex items-center justify-center">
        <div className="w-8 h-8 border-4 border-cyan-500/20 border-t-cyan-500 rounded-full animate-spin"></div>
      </div>
    );
  }

  const now = new Date();
  const threeDaysLater = new Date(now.getTime() + 3 * 24 * 60 * 60 * 1000);

  const getStatusBadge = (tok: any) => {
    let mainBadge;
    if (tok.isDeleted) {
      mainBadge = (
        <span className="whitespace-nowrap px-2.5 py-1 rounded-full text-[10px] font-bold bg-rose-950/80 text-rose-300 border border-rose-500/40 flex items-center gap-1 w-max">
          <Ban className="w-3 h-3 text-rose-400" /> ĐÃ XÓA (SALE)
        </span>
      );
    } else if (tok.parentId || tok.parent) {
      // =======================================================================
      // [MOD FEATURE]: HIỂN THỊ CỜ TOKEN PHỤ (NV PHỤ & MÁY PHỤ)
      // =======================================================================
      const parentActive = tok.parent && !tok.parent.isDeleted && new Date(tok.parent.expireAt) >= now;
      const isDeviceSub = tok.parent ? tok.parent.deviceSnMd5 !== tok.deviceSnMd5 : false;

      if (isDeviceSub) {
        mainBadge = (
          <div className="flex flex-col gap-1">
            <span className="whitespace-nowrap px-2.5 py-1 rounded-full text-[10px] font-black bg-sky-500/20 text-sky-300 border border-sky-500/40 flex items-center gap-1 w-max shadow-sm shadow-sky-500/10">
              <Smartphone className="w-3 h-3 text-sky-400" /> TOKEN MÁY PHỤ
            </span>
            {tok.parent?.deviceSnMd5 && (
              <span className="text-[10px] text-slate-400 font-mono flex items-center gap-1">
                Máy chính: <span className="text-cyan-300 font-bold" title={tok.parent.deviceSnMd5}>{tok.parent.deviceSnMd5.substring(0, 8)}...</span>
                {parentActive ? (
                  <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 inline-block" title="Token máy chính đang Active" />
                ) : (
                  <span className="w-1.5 h-1.5 rounded-full bg-rose-400 inline-block" title="Token máy chính đã hết hạn" />
                )}
              </span>
            )}
          </div>
        );
      } else {
        mainBadge = (
          <div className="flex flex-col gap-1">
            <span className="whitespace-nowrap px-2.5 py-1 rounded-full text-[10px] font-black bg-indigo-500/20 text-indigo-300 border border-indigo-500/40 flex items-center gap-1 w-max shadow-sm shadow-indigo-500/10">
              <Link2 className="w-3 h-3 text-indigo-400" /> TOKEN NV PHỤ
            </span>
            {tok.parent?.characterUid && (
              <span className="text-[10px] text-slate-400 font-mono flex items-center gap-1">
                UID Cha: <span className="text-cyan-300 font-bold">{tok.parent.characterUid}</span>
                {parentActive ? (
                  <span className="w-1.5 h-1.5 rounded-full bg-emerald-400 inline-block" title="Token cha đang Active" />
                ) : (
                  <span className="w-1.5 h-1.5 rounded-full bg-rose-400 inline-block" title="Token cha đã hết hạn" />
                )}
              </span>
            )}
          </div>
        );
      }
    } else {
      mainBadge = txnStatusBadge(tok, now, threeDaysLater);
    }

    // Token phụ: hạn theo giao dịch riêng -> hiện thêm nhãn khi không còn hoạt động
    const subExtra =
      (tok.parentId || tok.parent) && !tok.isDeleted && ['EXPIRED', 'FORCE_EXPIRED', 'PENDING'].includes(tok.txnStatus)
        ? txnStatusBadge(tok, now, threeDaysLater)
        : null;

    return (
      <div className="flex items-center gap-1.5 flex-wrap">
        {mainBadge}
        {subExtra}
        {tok._count?.children > 0 && (
          <span className="whitespace-nowrap px-2 py-0.5 rounded-full text-[10px] font-bold bg-cyan-500/20 text-cyan-300 border border-cyan-500/30 flex items-center gap-1">
            <GitFork className="w-2.5 h-2.5" /> +{tok._count.children} Phụ
          </span>
        )}
      </div>
    );
  };

  const renderLastOnline = (tok: any) => {
    if (!tok.lastOnline) {
      return <span className="text-slate-500 italic text-[11px]">Chưa online</span>;
    }
    const diffMs = Date.now() - new Date(tok.lastOnline).getTime();
    const diffMins = Math.floor(diffMs / 60000);
    const isOnline = diffMins <= 2;

    const charInfo = tok.lastCharacterName ? (
      <span className="text-slate-300 font-semibold text-[11px] block truncate max-w-[130px]" title={`${tok.lastCharacterName} (${tok.lastServerName || 'N/A'})`}>
        {tok.lastCharacterName} {tok.lastServerName ? `(${tok.lastServerName})` : ''}
      </span>
    ) : null;

    if (isOnline) {
      return (
        <div className="flex flex-col">
          <span className="inline-flex items-center gap-1.5 text-emerald-400 font-bold text-[11px]">
            <span className="w-2 h-2 rounded-full bg-emerald-400 animate-pulse"></span>
            Online
          </span>
          {charInfo}
        </div>
      );
    }

    let timeStr = '';
    if (diffMins < 60) {
      timeStr = `${diffMins}p trước`;
    } else if (diffMins < 1440) {
      timeStr = `${Math.floor(diffMins / 60)}h trước`;
    } else {
      timeStr = new Date(tok.lastOnline).toLocaleDateString('vi-VN', { day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' });
    }

    return (
      <div className="flex flex-col">
        <span className="text-slate-400 text-[11px]">{timeStr}</span>
        {charInfo}
      </div>
    );
  };

  const filterOptions = [
    { label: 'TẤT CẢ', value: 'ALL' },
    { label: 'ĐANG HOẠT ĐỘNG', value: 'ACTIVE' },
    { label: 'SẮP HẾT HẠN (≤3D)', value: 'EXPIRING_SOON' },
    { label: 'ĐÃ HẾT HẠN', value: 'EXPIRED' },
    ...(user.role === 'ADMIN' ? [{ label: 'ĐÃ XÓA (BY SALE)', value: 'DELETED' }] : []),
  ];

  const startRecord = pagination.total === 0 ? 0 : (pagination.page - 1) * pagination.limit + 1;
  const endRecord = Math.min(pagination.page * pagination.limit, pagination.total);

  return (
    <div className="flex h-[100dvh] overflow-hidden bg-[#0b0f19]">
      <Sidebar userRole={user.role} />

      <div className="flex-1 flex flex-col min-w-0 min-h-0">
        <Navbar user={user} />

        <main className="p-4 sm:p-6 md:p-8 flex flex-col gap-6 flex-1 min-h-0 overflow-y-auto">
          {toast && <Toast message={toast.message} type={toast.type} onClose={() => setToast(null)} />}
          {renewToken && (
            <RenewTokenModal
              token={renewToken}
              isAdmin={user?.role === 'ADMIN'}
              onClose={() => setRenewToken(null)}
              onError={(m) => setToast({ message: m, type: 'error' })}
              onDone={(m) => {
                setRenewToken(null);
                setToast({ message: m, type: 'success' });
                fetchTokens(search, statusFilter, createdByFilter, page, limit);
              }}
            />
          )}

          {/* Top Bar */}
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
              <h1 className="text-2xl font-bold text-white flex items-center gap-2">
                Quản Lý Token Bản Quyền
                <Key className="w-5 h-5 text-cyan-400" />
              </h1>
              <p className="text-xs text-slate-400 mt-1">
                Danh sách toàn bộ token kích hoạt, kiểm tra trạng thái và lịch sử cập nhật
              </p>
            </div>

            <Link
              href="/tokens/create"
              className="px-5 py-2.5 gradient-button text-white text-sm font-semibold rounded-xl shadow-lg shadow-cyan-500/20 flex items-center gap-2 self-start sm:self-auto hover:scale-105 transition"
            >
              <PlusCircle className="w-4 h-4" />
              KÍCH HOẠT TOKEN MỚI
            </Link>
          </div>

          {/* Search & Filter Bar */}
          <div className="glass-card p-4 rounded-2xl flex flex-col md:flex-row gap-4 items-center justify-between">
            <form onSubmit={handleSearchSubmit} className="relative flex-1 w-full">
              <Search className="w-4 h-4 absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-500" />
              <input
                type="text"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Tìm theo Khách hàng, Mã MD5, UID nhân vật hoặc Key..."
                className="w-full pl-10 pr-4 py-2.5 bg-slate-900/90 border border-slate-800 rounded-xl text-slate-100 placeholder-slate-500 focus:outline-none focus:border-cyan-500 text-xs transition"
              />
            </form>

            {/* Filter by Creator for Admin */}
            {user.role === 'ADMIN' && usersList.length > 0 && (
              <div className="flex items-center gap-2 bg-slate-900/90 border border-slate-800 px-3 py-2 rounded-xl max-w-full min-w-0 md:shrink-0">
                <Users className="w-3.5 h-3.5 text-cyan-400" />
                <span className="text-[11px] text-slate-400 whitespace-nowrap">Người tạo:</span>
                <select
                  value={createdByFilter}
                  onChange={(e) => handleCreatedByChange(e.target.value)}
                  className="min-w-0 max-w-full truncate bg-slate-800 text-slate-200 text-[11px] font-semibold rounded-lg px-2.5 py-1 border border-slate-700 focus:outline-none focus:border-cyan-500 cursor-pointer"
                >
                  <option value="ALL">Tất cả nhân viên</option>
                  {usersList.map((u: any) => (
                    <option key={u.id} value={u.id}>
                      {u.displayName} ({u.username})
                    </option>
                  ))}
                </select>
              </div>
            )}

            <div className="flex items-center gap-2 overflow-x-auto w-full md:w-auto">
              {filterOptions.map((filter) => (
                <button
                  key={filter.value}
                  onClick={() => handleStatusChange(filter.value)}
                  className={`px-3 py-2 rounded-xl text-[11px] font-semibold whitespace-nowrap transition ${
                    statusFilter === filter.value
                      ? 'bg-cyan-500/20 text-cyan-300 border border-cyan-500/40 shadow-sm'
                      : 'bg-slate-900/50 text-slate-400 hover:bg-slate-800'
                  }`}
                >
                  {filter.label}
                </button>
              ))}
            </div>
          </div>

          {/* Tokens Table Card */}
          <div className="glass-card p-4 sm:p-6 rounded-2xl space-y-4 overflow-hidden flex-none md:flex-1 shrink-0 md:min-h-[500px] flex flex-col">
            <ColumnHideStyle tableId="customer-token-table" hidden={colVis.hidden} />
            <div className="flex justify-end shrink-0">
              <ColumnPicker columns={TOKEN_COLUMNS} hidden={colVis.hidden} onToggle={colVis.toggle} onReset={colVis.reset} />
            </div>
            {loading ? (
              <div className="py-12 text-center text-slate-400 text-xs flex items-center justify-center gap-2">
                <div className="w-5 h-5 border-2 border-cyan-500/20 border-t-cyan-500 rounded-full animate-spin"></div>
                Đang tải danh sách Token từ Server...
              </div>
            ) : (
              <div className="overflow-auto h-[500px] md:h-auto md:flex-1 md:min-h-0">
                <table id="customer-token-table" className="w-full text-left text-xs text-slate-300">
                  <thead className="sticky top-0 z-10 bg-slate-900 uppercase text-slate-400 border-b border-slate-800 text-[11px] whitespace-nowrap">
                    <tr>
                      <th className="py-3.5 px-4">Trạng Thái</th>
                      <th className="py-3.5 px-4">Khách Hàng</th>
                      <th className="py-3.5 px-4">Mã Thiết Bị (MD5)</th>
                      <th className="py-3.5 px-4">UID Nhân Vật</th>
                      <th className="py-3.5 px-4">Gói VIP / Loại</th>
                      <th className="py-3.5 px-4">Hạn Sử Dụng</th>
                      <th className="py-3.5 px-4">Online Gần Nhất</th>
                      <th className="py-3.5 px-4">Giá Tiền</th>
                      <th className="py-3.5 px-4">Người Tạo</th>
                      <th className="py-3.5 px-4 text-right">Thao Tác</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-800/60">
                    {tokens.map((tok) => {
                      const apiUrl = `${window.location.origin}/api/v1/config?sn=${tok.deviceSnMd5}&uid=${tok.characterUid}`;
                      return (
                        <tr
                          key={tok.id}
                          onClick={() => router.push(`/tokens/${tok.id}`)}
                          className="hover:bg-slate-800/50 cursor-pointer transition"
                        >
                          <td className="py-3.5 px-4">{getStatusBadge(tok)}</td>
                          <td className="py-3.5 px-4 font-semibold text-amber-300 whitespace-nowrap">
                            {tok.customerName || <span className="text-slate-500 font-normal italic">Chưa nhập</span>}
                            <span className="block mt-0.5 text-[10px] font-normal font-mono italic text-cyan-300/80" title={tok.deviceSnMd5}>
                              {String(tok.deviceSnMd5 || '').substring(0, 10)}...
                            </span>
                            <span className="block text-[10px] font-normal font-mono italic text-slate-400" title={tok.characterUid}>
                              {String(tok.characterUid || '').substring(0, 10)}...
                            </span>
                          </td>
                          <td className="py-3.5 px-4 font-mono font-bold text-cyan-300">
                            {tok.deviceSnMd5}
                          </td>
                          <td className="py-3.5 px-4 font-mono text-slate-200 font-medium">
                            {tok.characterUid}
                          </td>
                          <td className="py-3.5 px-4 whitespace-nowrap">
                            <span className="inline-flex items-center justify-center px-2.5 py-1 rounded-lg bg-indigo-500/10 text-indigo-300 border border-indigo-500/20 font-semibold text-xs whitespace-nowrap">
                              {tok.vipPackage?.name || (tok.isCustom ? 'Custom Config' : 'Mặc Định')}
                            </span>
                          </td>
                          <td className="py-3.5 px-4 font-medium text-slate-200 whitespace-nowrap">
                            {tok.parent ? (() => {
                              const isDeviceSub = tok.parent.deviceSnMd5 !== tok.deviceSnMd5;
                              return (
                                <div className="flex flex-col">
                                  {isDeviceSub ? (
                                    <span className="text-sky-300 font-semibold flex items-center gap-1">
                                      <Smartphone className="w-3 h-3" /> Theo Máy Chính
                                    </span>
                                  ) : (
                                    <span className="text-indigo-300 font-semibold flex items-center gap-1">
                                      <Link2 className="w-3 h-3" /> Theo Token Cha
                                    </span>
                                  )}
                                  <span className="text-[10px] text-slate-400">
                                    Hết hạn: {new Date(tok.expireAt).toLocaleDateString('vi-VN')}
                                  </span>
                                </div>
                              );
                            })() : (
                              <span>{new Date(tok.expireAt).toLocaleDateString('vi-VN')} ({Math.round(Number(tok.durationDays) * 100) / 100}d)</span>
                            )}
                          </td>
                          <td className="py-3.5 px-4 whitespace-nowrap">
                            {renderLastOnline(tok)}
                          </td>
                          <td className="py-3.5 px-4 font-semibold text-emerald-400" title="Giá mỗi kỳ / Tổng đã thu">
                            {tok.isTest ? (
                              <span className="whitespace-nowrap px-2 py-0.5 rounded-full text-[10px] font-black bg-purple-500/20 text-purple-300 border border-purple-500/40 tracking-wider">
                                [TEST]
                              </span>
                            ) : (
                              <>{tok.price.toLocaleString('vi-VN')} đ</>
                            )}
                            {!tok.isTest && tok.totalPaid !== undefined && tok.totalPaid !== tok.price && (
                              <span className="block text-[10px] font-normal text-slate-400">Σ {Number(tok.totalPaid).toLocaleString('vi-VN')} đ</span>
                            )}
                          </td>
                          <td className="py-3.5 px-4 text-slate-400">{tok.createdBy?.displayName}</td>
                          <td className="py-3.5 px-4 text-right whitespace-nowrap" onClick={(e) => e.stopPropagation()}>
                            <div className="inline-flex flex-nowrap items-center justify-end gap-1.5 whitespace-nowrap">
                              <button
                                onClick={(e) => {
                                  e.stopPropagation();
                                  handleCopyText(tok.encryptedToken, 'Token mã hóa');
                                }}
                                className="h-8 w-8 inline-flex items-center justify-center bg-slate-800 hover:bg-slate-700 text-slate-300 rounded-lg border border-slate-700/60 transition"
                                title="Copy Token mã hóa"
                              >
                                <Copy className="w-3.5 h-3.5" />
                              </button>

                              <button
                                onClick={(e) => {
                                  e.stopPropagation();
                                  handleCopyText(apiUrl, 'API URL');
                                }}
                                className="h-8 w-8 inline-flex items-center justify-center bg-slate-800 hover:bg-slate-700 text-slate-300 rounded-lg border border-slate-700/60 transition"
                                title="Copy Endpoint API cho Mod"
                              >
                                <ExternalLink className="w-3.5 h-3.5" />
                              </button>

                              <Link
                                href={`/tokens/${tok.id}`}
                                onClick={(e) => e.stopPropagation()}
                                className="h-8 px-3 shrink-0 whitespace-nowrap inline-flex items-center justify-center bg-cyan-600/20 hover:bg-cyan-600/30 text-cyan-300 border border-cyan-500/30 rounded-lg font-semibold text-[11px] transition"
                              >
                                Chi tiết ({tok._count?.notes || 0})
                              </Link>

                              {/* Gia hạn (ghi sổ thanh toán) - token phụ kế thừa hạn từ cha nên không gia hạn riêng */}
                              {!tok.isDeleted && !tok.parentId && true && (
                                <button
                                  onClick={(e) => {
                                    e.stopPropagation();
                                    setRenewToken(tok);
                                  }}
                                  className="h-8 px-2.5 shrink-0 whitespace-nowrap inline-flex items-center justify-center bg-emerald-600/20 hover:bg-emerald-600/30 text-emerald-400 border border-emerald-500/30 rounded-lg font-semibold text-[11px] transition"
                                  title="Gia hạn Token"
                                >
                                  <RefreshCw className="w-3.5 h-3.5 mr-1" /> Gia hạn
                                </button>
                              )}

                              {/* Restore Button for Admin when Token is Soft-Deleted */}
                              {user.role === 'ADMIN' && tok.isDeleted && (
                                <button
                                  onClick={(e) => {
                                    e.stopPropagation();
                                    handleRestoreToken(tok.id, tok.deviceSnMd5);
                                  }}
                                  className="h-8 px-2.5 inline-flex items-center justify-center bg-emerald-600/20 hover:bg-emerald-600/30 text-emerald-400 border border-emerald-500/30 rounded-lg font-semibold text-[11px] transition"
                                  title="Khôi phục Token"
                                >
                                  <RotateCcw className="w-3.5 h-3.5 mr-1" /> Khôi phục
                                </button>
                              )}

                              {/* Delete Button */}
                              <button
                                onClick={(e) => {
                                  e.stopPropagation();
                                  handleDeleteToken(tok.id, tok.deviceSnMd5, user.role === 'ADMIN' && tok.isDeleted);
                                }}
                                className="h-8 w-8 inline-flex items-center justify-center bg-rose-500/10 hover:bg-rose-500/20 text-rose-400 border border-rose-500/20 rounded-lg transition"
                                title={
                                  user.role === 'ADMIN' && tok.isDeleted
                                    ? 'Xóa vĩnh viễn khỏi Database'
                                    : 'Xóa Token (Hủy kích hoạt)'
                                }
                              >
                                <Trash2 className="w-3.5 h-3.5" />
                              </button>
                            </div>
                          </td>
                        </tr>
                      );
                    })}

                    {tokens.length === 0 && (
                      <tr>
                        <td colSpan={8} className="py-10 text-center text-slate-500 italic">
                          Không tìm thấy token nào phù hợp
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
              </div>
            )}

            {/* Server-side Pagination Bar */}
            <div className="shrink-0 pt-4 border-t border-slate-800 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs">
              <div className="flex items-center gap-3 text-slate-400">
                <span>Hiển thị <strong className="text-slate-200">{startRecord}</strong> - <strong className="text-slate-200">{endRecord}</strong> trên tổng số <strong className="text-cyan-400">{pagination.total}</strong> Token</span>
                
                {/* Page Size Selector (20 - 50 - 100) */}
                <div className="flex items-center gap-1.5 ml-2 border-l border-slate-800 pl-3">
                  <span className="text-[11px]">Xem:</span>
                  {[20, 50, 100].map((sz) => (
                    <button
                      key={sz}
                      onClick={() => handleLimitChange(sz)}
                      className={`px-2 py-0.5 rounded text-[11px] font-semibold transition ${
                        limit === sz
                          ? 'bg-cyan-500/20 text-cyan-300 border border-cyan-500/40'
                          : 'bg-slate-900 text-slate-400 hover:text-white'
                      }`}
                    >
                      {sz}
                    </button>
                  ))}
                </div>
              </div>

              {/* Navigation Controls */}
              <div className="flex items-center gap-1.5">
                <button
                  onClick={() => handlePageChange(page - 1)}
                  disabled={page <= 1}
                  className="p-1.5 rounded-lg bg-slate-900 border border-slate-800 text-slate-300 hover:text-white disabled:opacity-40 disabled:cursor-not-allowed transition"
                  title="Trang trước"
                >
                  <ChevronLeft className="w-4 h-4" />
                </button>

                <div className="px-3 py-1 bg-slate-900 border border-slate-800 rounded-lg text-slate-200 text-xs font-semibold">
                  Trang <span className="text-cyan-400">{page}</span> / {pagination.totalPages}
                </div>

                <button
                  onClick={() => handlePageChange(page + 1)}
                  disabled={page >= pagination.totalPages}
                  className="p-1.5 rounded-lg bg-slate-900 border border-slate-800 text-slate-300 hover:text-white disabled:opacity-40 disabled:cursor-not-allowed transition"
                  title="Trang sau"
                >
                  <ChevronRight className="w-4 h-4" />
                </button>
              </div>
            </div>
          </div>
        </main>
      </div>
    </div>
  );
}
