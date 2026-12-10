"use client";

import { useEffect, useState } from "react";

const API = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8000/api/v1";

interface Analytics {
  dau: number;
  mau: number;
  yau: number;
  total_registered_users: number;
}

interface StationConnectorItem {
  name: string;
  current_type: string;
  power_kw: number | null;
}

interface StationPriceItem {
  current_type: string;
  price_per_kwh_uzs: number | null;
}

interface StationItem {
  id: number;
  name: string;
  address: string;
  latitude: number;
  longitude: number;
  opening_hours?: string;
  connectors?: StationConnectorItem[];
  prices?: StationPriceItem[];
}

interface ReportItem {
  id: number;
  station_id: number;
  report_type: string;
  description: string;
  status: string;
}

interface UserItem {
  id: number;
  email: string;
  full_name: string | null;
  preferred_language: string;
  is_active: boolean;
  created_at: string;
}

interface ActivityItem {
  id: number;
  action: string;
  target_type: string;
  target_id: string;
  details: string | null;
  created_at: string;
}

export default function AdminDashboard() {
  const [token, setToken] = useState<string | null>(null);
  const [role, setRole] = useState<string>("");
  const [email, setEmail] = useState("admin@evtashkent.uz");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");

  const [tab, setTab] = useState<"stations" | "users" | "reports" | "activity">("stations");
  const [analytics, setAnalytics] = useState<Analytics | null>(null);
  const [stations, setStations] = useState<StationItem[]>([]);
  const [reports, setReports] = useState<ReportItem[]>([]);
  const [users, setUsers] = useState<UserItem[]>([]);
  const [activity, setActivity] = useState<ActivityItem[]>([]);
  const [showExtraDetails, setShowExtraDetails] = useState<boolean>(false);

  const [editingId, setEditingId] = useState<number | null>(null);
  const [name, setName] = useState("");
  const [address, setAddress] = useState("");
  const [lat, setLat] = useState("");
  const [lng, setLng] = useState("");
  const [connectorCode, setConnectorCode] = useState("GB/T DC");
  const [currentType, setCurrentType] = useState("DC");
  const [powerKw, setPowerKw] = useState("120");
  const [openingHours, setOpeningHours] = useState("24/7");
  const [acPrice, setAcPrice] = useState("");
  const [dcPrice, setDcPrice] = useState("");
  const [stationMsg, setStationMsg] = useState<{ type: "ok" | "err"; text: string } | null>(null);
  const [saving, setSaving] = useState(false);

  async function loadAll(authToken: string) {
    try {
      const headers = { Authorization: "Bearer " + authToken };
      const [aRes, sRes, rRes, cfgRes, uRes, actRes] = await Promise.all([
        fetch(API + "/admin/analytics", { headers }),
        fetch(API + "/stations"),
        fetch(API + "/admin/reports", { headers }),
        fetch(API + "/admin/settings", { headers }),
        fetch(API + "/admin/users", { headers }),
        fetch(API + "/admin/activity", { headers }),
      ]);
      if (aRes.status === 401) {
        localStorage.removeItem("ev_admin_token");
        setToken(null);
        setError("Sessiya tugagan, qayta kiring.");
        return;
      }
      if (aRes.ok) setAnalytics(await aRes.json());
      if (sRes.ok) {
        const data = await sRes.json();
        setStations(data.items || []);
      }
      if (rRes.ok) setReports(await rRes.json());
      if (cfgRes.ok) {
        const cfg = await cfgRes.json();
        setShowExtraDetails(Boolean(cfg.show_extra_station_details));
      }
      if (uRes.ok) setUsers(await uRes.json());
      if (actRes.ok) setActivity(await actRes.json());
    } catch {
      setStationMsg({ type: "err", text: "Backendga ulanib bo'lmadi (127.0.0.1:8000 ishlayaptimi?)." });
    }
  }

  useEffect(() => {
    const saved = localStorage.getItem("ev_admin_token");
    if (saved) {
      setToken(saved);
      loadAll(saved);
    }
  }, []);

  async function handleLogin(e: React.FormEvent) {
    e.preventDefault();
    setError("");
    try {
      const res = await fetch(API + "/admin/login", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email, password }),
      });
      if (!res.ok) {
        setError("Email yoki parol noto'g'ri");
        return;
      }
      const data = await res.json();
      localStorage.setItem("ev_admin_token", data.access_token);
      setToken(data.access_token);
      setRole(data.role);
      await loadAll(data.access_token);
    } catch {
      setError("Backendga ulanib bo'lmadi.");
    }
  }

  async function handleToggleExtraDetails() {
    if (!token) return;
    const nextVal = !showExtraDetails;
    setShowExtraDetails(nextVal);
    await fetch(API + "/admin/settings", {
      method: "PUT",
      headers: { "Content-Type": "application/json", Authorization: "Bearer " + token },
      body: JSON.stringify({ show_extra_station_details: nextVal }),
    });
    await loadAll(token);
  }

  function startEdit(s: StationItem) {
    setEditingId(s.id);
    setName(s.name);
    setAddress(s.address);
    setLat(String(s.latitude));
    setLng(String(s.longitude));
    setOpeningHours(s.opening_hours && s.opening_hours !== "Unknown" ? s.opening_hours : "24/7");
    if (s.connectors && s.connectors.length > 0) {
      setConnectorCode(s.connectors[0].name);
      setCurrentType(s.connectors[0].current_type);
      setPowerKw(s.connectors[0].power_kw ? String(s.connectors[0].power_kw) : "");
    }
    const ac = s.prices?.find((p) => p.current_type === "AC")?.price_per_kwh_uzs;
    const dc = s.prices?.find((p) => p.current_type === "DC")?.price_per_kwh_uzs;
    setAcPrice(ac ? String(ac) : "");
    setDcPrice(dc ? String(dc) : "");
    setStationMsg(null);
  }

  function cancelEdit() {
    setEditingId(null);
    setName("");
    setAddress("");
    setLat("");
    setLng("");
    setAcPrice("");
    setDcPrice("");
  }

  async function handleSaveStation(e: React.FormEvent) {
    e.preventDefault();
    if (!token || saving) return;
    setStationMsg(null);

    const parsedLat = parseFloat(lat.replace(",", ".").trim());
    const parsedLng = parseFloat(lng.replace(",", ".").trim());
    if (Number.isNaN(parsedLat) || Number.isNaN(parsedLng)) {
      setStationMsg({ type: "err", text: "Latitude va Longitude raqam bo'lishi kerak." });
      return;
    }

    const parsedPower = parseFloat(powerKw.replace(",", ".").trim());
    const parsedAc = parseInt(acPrice.trim(), 10);
    const parsedDc = parseInt(dcPrice.trim(), 10);

    setSaving(true);
    try {
      const url = editingId ? API + "/admin/stations/" + editingId : API + "/admin/stations";
      const method = editingId ? "PATCH" : "POST";
      const res = await fetch(url, {
        method,
        headers: {
          "Content-Type": "application/json",
          Authorization: "Bearer " + token,
        },
        body: JSON.stringify({
          name: name.trim(),
          address: address.trim(),
          latitude: parsedLat,
          longitude: parsedLng,
          source: "Admin Panel",
          verification_status: "verified",
          connector_code: connectorCode.trim(),
          current_type: currentType,
          power_kw: Number.isNaN(parsedPower) ? null : parsedPower,
          opening_hours: openingHours.trim() || null,
          ac_price_uzs: Number.isNaN(parsedAc) ? null : parsedAc,
          dc_price_uzs: Number.isNaN(parsedDc) ? null : parsedDc,
        }),
      });
      if (!res.ok) {
        const errText = await res.text();
        setStationMsg({ type: "err", text: "Xato (" + res.status + "): " + errText });
        return;
      }
      setStationMsg({
        type: "ok",
        text: editingId ? "Stansiya yangilandi!" : "Stansiya muvaffaqiyatli qo'shildi!",
      });
      cancelEdit();
      await loadAll(token);
    } catch {
      setStationMsg({ type: "err", text: "Backendga ulanib bo'lmadi." });
    } finally {
      setSaving(false);
    }
  }

  async function handleDeleteStation(id: number) {
    if (!token) return;
    await fetch(API + "/admin/stations/" + id, {
      method: "DELETE",
      headers: { Authorization: "Bearer " + token },
    });
    await loadAll(token);
  }

  async function handleReportStatus(id: number, status: string) {
    if (!token) return;
    await fetch(API + "/admin/reports/" + id, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", Authorization: "Bearer " + token },
      body: JSON.stringify({ status }),
    });
    await loadAll(token);
  }

  if (!token) {
    return (
      <main className="min-h-screen bg-neutral-950 text-white flex items-center justify-center p-6">
        <form onSubmit={handleLogin} className="w-full max-w-md bg-neutral-900 border border-neutral-800 rounded-2xl p-8 space-y-4">
          <h1 className="text-2xl font-bold tracking-tight">EV TASHKENT Admin</h1>
          <p className="text-sm text-neutral-400">Faqat administratorlar uchun.</p>
          {error && <div className="text-sm text-red-400 bg-red-950/50 border border-red-900 rounded-lg p-3">{error}</div>}
          <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} placeholder="Admin email" className="w-full px-4 py-2.5 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
          <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} placeholder="Parol" className="w-full px-4 py-2.5 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
          <button type="submit" className="w-full py-2.5 rounded-xl bg-white text-black font-semibold text-sm hover:bg-neutral-200 transition">Kirish</button>
        </form>
      </main>
    );
  }

  return (
    <main className="min-h-screen bg-neutral-950 text-white p-6 md:p-10 space-y-6">
      <header className="flex items-center justify-between border-b border-neutral-800 pb-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">EV TASHKENT Admin</h1>
          <p className="text-xs text-neutral-400">Rol: {role || "admin"}</p>
        </div>
        <button onClick={() => { localStorage.removeItem("ev_admin_token"); setToken(null); }} className="px-4 py-2 rounded-xl border border-neutral-700 text-sm hover:bg-neutral-900">Chiqish</button>
      </header>

      <section className="grid grid-cols-2 md:grid-cols-4 gap-4">
        {[
          { label: "DAU (Kunlik faol)", value: analytics?.dau ?? 0 },
          { label: "MAU (Oylik faol)", value: analytics?.mau ?? 0 },
          { label: "YAU (Yillik faol)", value: analytics?.yau ?? 0 },
          { label: "Jami ro'yxatdan o'tganlar", value: analytics?.total_registered_users ?? 0 },
        ].map((m) => (
          <div key={m.label} className="bg-neutral-900 border border-neutral-800 rounded-2xl p-5">
            <div className="text-xs text-neutral-400">{m.label}</div>
            <div className="text-3xl font-bold mt-2">{m.value}</div>
          </div>
        ))}
      </section>

      <section className="bg-neutral-900 border border-neutral-800 rounded-2xl p-5 flex flex-wrap items-center justify-between gap-4">
        <div>
          <h2 className="text-base font-semibold">Ilova ko&apos;rinishi: Qo&apos;shimcha ma&apos;lumotlar</h2>
          <p className="text-xs text-neutral-400 mt-1">
            O&apos;chiq bo&apos;lsa foydalanuvchiga faqat stansiya nomi, manzili, tipi va marshrut ko&apos;rinadi.
          </p>
        </div>
        <button
          onClick={handleToggleExtraDetails}
          className={showExtraDetails ? "px-5 py-2.5 rounded-xl bg-emerald-500 text-black font-semibold text-sm" : "px-5 py-2.5 rounded-xl bg-neutral-800 text-white border border-neutral-700 font-semibold text-sm"}
        >
          {showExtraDetails ? "YOQILGAN (Hammasi ko'rinadi)" : "O'CHIRILGAN (Faqat manzil va tip)"}
        </button>
      </section>

      <nav className="flex flex-wrap gap-2">
        {[
          { id: "stations", label: "Stansiyalar (" + stations.length + ")" },
          { id: "users", label: "Foydalanuvchilar (" + users.length + ")" },
          { id: "reports", label: "Shikoyatlar (" + reports.length + ")" },
          { id: "activity", label: "Harakatlar (" + activity.length + ")" },
        ].map((t) => (
          <button
            key={t.id}
            onClick={() => setTab(t.id as "stations" | "users" | "reports" | "activity")}
            className={tab === t.id ? "px-4 py-2 rounded-xl bg-white text-black font-semibold text-sm" : "px-4 py-2 rounded-xl bg-neutral-900 border border-neutral-800 text-neutral-300 text-sm hover:bg-neutral-800"}
          >
            {t.label}
          </button>
        ))}
      </nav>

      {tab === "stations" && (
        <section className="grid md:grid-cols-2 gap-6">
          <form onSubmit={handleSaveStation} className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 space-y-3">
            <div className="flex items-center justify-between">
              <h2 className="text-lg font-semibold">{editingId ? "Stansiyani tahrirlash #" + editingId : "Yangi stansiya qo'shish"}</h2>
              {editingId && (
                <button type="button" onClick={cancelEdit} className="text-xs text-neutral-400 hover:text-white">Bekor qilish</button>
              )}
            </div>
            {stationMsg && (
              <div className={stationMsg.type === "ok" ? "text-sm rounded-lg p-3 border text-green-400 bg-green-950/50 border-green-900" : "text-sm rounded-lg p-3 border text-red-400 bg-red-950/50 border-red-900"}>
                {stationMsg.text}
              </div>
            )}
            <input value={name} onChange={(e) => setName(e.target.value)} placeholder="Stansiya nomi" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
            <input value={address} onChange={(e) => setAddress(e.target.value)} placeholder="To'liq Toshkent manzili" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
            <input value={lat} onChange={(e) => setLat(e.target.value)} placeholder="Latitude (masalan: 41.3111)" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
            <input value={lng} onChange={(e) => setLng(e.target.value)} placeholder="Longitude (masalan: 69.2797)" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
            <select value={connectorCode} onChange={(e) => setConnectorCode(e.target.value)} className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm">
              <option value="GB/T DC">Tipi: GB/T DC</option>
              <option value="CCS2">Tipi: CCS2</option>
              <option value="Type 2">Tipi: Type 2 (AC)</option>
              <option value="GB/T AC">Tipi: GB/T AC</option>
              <option value="CHAdeMO">Tipi: CHAdeMO</option>
            </select>
            <select value={currentType} onChange={(e) => setCurrentType(e.target.value)} className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm">
              <option value="DC">Tok turi: DC (Tezkor)</option>
              <option value="AC">Tok turi: AC (Sekin)</option>
            </select>
            <input value={powerKw} onChange={(e) => setPowerKw(e.target.value)} placeholder="Quvvati kW (masalan: 120)" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" />
            <input value={openingHours} onChange={(e) => setOpeningHours(e.target.value)} placeholder="Ish vaqti (masalan: 24/7)" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" />
            <input value={acPrice} onChange={(e) => setAcPrice(e.target.value)} placeholder="AC narxi UZS/kWh (ixtiyoriy)" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" />
            <input value={dcPrice} onChange={(e) => setDcPrice(e.target.value)} placeholder="DC narxi UZS/kWh (ixtiyoriy)" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" />
            <button type="submit" disabled={saving} className="w-full py-2.5 rounded-xl bg-white text-black font-semibold text-sm hover:bg-neutral-200 disabled:opacity-50">
              {saving ? "Saqlanmoqda..." : (editingId ? "O'zgarishlarni saqlash" : "Stansiyani saqlash")}
            </button>
          </form>

          <div className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 space-y-3">
            <h2 className="text-lg font-semibold">Stansiyalar ({stations.length})</h2>
            {stations.length === 0 ? (
              <p className="text-sm text-neutral-400">Hozircha stansiya qo&apos;shilmagan.</p>
            ) : (
              <div className="space-y-2 max-h-[520px] overflow-y-auto">
                {stations.map((s) => (
                  <div key={s.id} className="flex items-center justify-between p-3 rounded-xl bg-neutral-950 border border-neutral-800 gap-3">
                    <div className="min-w-0">
                      <div className="font-medium text-sm truncate">{s.name}</div>
                      <div className="text-xs text-neutral-400 truncate">{s.address}</div>
                      {s.connectors && s.connectors.length > 0 && (
                        <div className="text-xs text-emerald-400 mt-1">
                          {s.connectors.map((c) => c.name + (c.power_kw ? " " + c.power_kw + "kW" : "")).join(", ")}
                        </div>
                      )}
                    </div>
                    <div className="flex items-center gap-3 shrink-0">
                      <button onClick={() => startEdit(s)} className="text-xs text-emerald-400 hover:underline">Tahrirlash</button>
                      <button onClick={() => handleDeleteStation(s.id)} className="text-xs text-red-400 hover:underline">O&apos;chirish</button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        </section>
      )}

      {tab === "users" && (
        <section className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 space-y-3">
          <h2 className="text-lg font-semibold">Ro&apos;yxatdan o&apos;tgan foydalanuvchilar ({users.length})</h2>
          {users.length === 0 ? (
            <p className="text-sm text-neutral-400">Hozircha foydalanuvchi yo&apos;q.</p>
          ) : (
            <div className="space-y-2">
              {users.map((u) => (
                <div key={u.id} className="flex items-center justify-between p-3 rounded-xl bg-neutral-950 border border-neutral-800 text-sm">
                  <div>
                    <div className="font-medium">{u.email}</div>
                    <div className="text-xs text-neutral-400">{u.full_name || "Ism kiritilmagan"} • Til: {u.preferred_language}</div>
                  </div>
                  <div className="text-xs text-neutral-500">{new Date(u.created_at).toLocaleDateString()}</div>
                </div>
              ))}
            </div>
          )}
        </section>
      )}

      {tab === "reports" && (
        <section className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 space-y-3">
          <h2 className="text-lg font-semibold">Foydalanuvchi shikoyatlari ({reports.length})</h2>
          {reports.length === 0 ? (
            <p className="text-sm text-neutral-400">Hozircha shikoyatlar yo&apos;q.</p>
          ) : (
            <div className="space-y-2">
              {reports.map((r) => (
                <div key={r.id} className="flex flex-wrap items-center justify-between gap-3 p-3 rounded-xl bg-neutral-950 border border-neutral-800 text-sm">
                  <div>
                    <span className="font-semibold">[{r.report_type}]</span> Stansiya #{r.station_id}: {r.description}
                    <span className="ml-2 text-xs text-emerald-400">({r.status})</span>
                  </div>
                  <div className="flex gap-2">
                    <button onClick={() => handleReportStatus(r.id, "in_review")} className="px-2.5 py-1 rounded-lg bg-neutral-800 text-xs">Ko&apos;rib chiqish</button>
                    <button onClick={() => handleReportStatus(r.id, "resolved")} className="px-2.5 py-1 rounded-lg bg-emerald-600 text-xs">Hal qilindi</button>
                    <button onClick={() => handleReportStatus(r.id, "rejected")} className="px-2.5 py-1 rounded-lg bg-red-700 text-xs">Rad etish</button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </section>
      )}

      {tab === "activity" && (
        <section className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 space-y-3">
          <h2 className="text-lg font-semibold">Oxirgi harakatlar va bildirishnomalar</h2>
          {activity.length === 0 ? (
            <p className="text-sm text-neutral-400">Hozircha harakatlar yo&apos;q.</p>
          ) : (
            <div className="space-y-2">
              {activity.map((a) => (
                <div key={a.id} className="flex items-center justify-between p-3 rounded-xl bg-neutral-950 border border-neutral-800 text-sm">
                  <div>
                    <span className="font-semibold text-emerald-400">{a.action}</span> • {a.target_type} #{a.target_id} {a.details ? "(" + a.details + ")" : ""}
                  </div>
                  <div className="text-xs text-neutral-500">{new Date(a.created_at).toLocaleString()}</div>
                </div>
              ))}
            </div>
          )}
        </section>
      )}
    </main>
  );
}
