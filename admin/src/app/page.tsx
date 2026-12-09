"use client";

import { useEffect, useState } from "react";

const API = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:8000/api/v1";

interface Analytics {
  dau: number;
  mau: number;
  yau: number;
  total_registered_users: number;
}

interface StationItem {
  id: number;
  name: string;
  address: string;
  latitude: number;
  longitude: number;
  verification_status: string;
  source: string;
}

interface ReportItem {
  id: number;
  station_id: number;
  report_type: string;
  description: string;
  status: string;
}

export default function AdminDashboard() {
  const [token, setToken] = useState<string | null>(null);
  const [role, setRole] = useState<string>("");
  const [email, setEmail] = useState("admin@evtashkent.uz");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");

  const [analytics, setAnalytics] = useState<Analytics | null>(null);
  const [stations, setStations] = useState<StationItem[]>([]);
  const [reports, setReports] = useState<ReportItem[]>([]);
  const [showExtraDetails, setShowExtraDetails] = useState<boolean>(false);

  const [name, setName] = useState("");
  const [address, setAddress] = useState("");
  const [lat, setLat] = useState("");
  const [lng, setLng] = useState("");
  const [connectorCode, setConnectorCode] = useState("GB/T DC");
  const [currentType, setCurrentType] = useState("DC");
  const [powerKw, setPowerKw] = useState("120");
  const [source, setSource] = useState("Official operator website");
  const [stationMsg, setStationMsg] = useState<{ type: "ok" | "err"; text: string } | null>(null);
  const [saving, setSaving] = useState(false);

  async function loadAll(authToken: string) {
    try {
      const headers = { Authorization: "Bearer " + authToken };
      const [aRes, sRes, rRes, cfgRes] = await Promise.all([
        fetch(API + "/admin/analytics", { headers }),
        fetch(API + "/stations"),
        fetch(API + "/admin/reports", { headers }),
        fetch(API + "/admin/settings", { headers }),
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
        setError("Invalid admin email or password");
        return;
      }
      const data = await res.json();
      localStorage.setItem("ev_admin_token", data.access_token);
      setToken(data.access_token);
      setRole(data.role);
      await loadAll(data.access_token);
    } catch {
      setError("Backendga ulanib bo'lmadi (uvicorn 8000-portda ishlayaptimi?).");
    }
  }

  async function handleToggleExtraDetails() {
    if (!token) return;
    const nextVal = !showExtraDetails;
    setShowExtraDetails(nextVal);
    await fetch(API + "/admin/settings", {
      method: "PUT",
      headers: {
        "Content-Type": "application/json",
        Authorization: "Bearer " + token,
      },
      body: JSON.stringify({ show_extra_station_details: nextVal }),
    });
  }

  async function handleCreateStation(e: React.FormEvent) {
    e.preventDefault();
    if (!token || saving) return;
    setStationMsg(null);

    const parsedLat = parseFloat(lat.replace(",", ".").trim());
    const parsedLng = parseFloat(lng.replace(",", ".").trim());
    if (Number.isNaN(parsedLat) || Number.isNaN(parsedLng)) {
      setStationMsg({ type: "err", text: "Latitude va Longitude raqam bo'lishi kerak (masalan: 41.3111 va 69.2797)." });
      return;
    }

    const parsedPower = parseFloat(powerKw.replace(",", ".").trim());
    setSaving(true);
    try {
      const res = await fetch(API + "/admin/stations", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: "Bearer " + token,
        },
        body: JSON.stringify({
          name: name.trim(),
          address: address.trim(),
          latitude: parsedLat,
          longitude: parsedLng,
          source: source.trim(),
          verification_status: "verified",
          connector_code: connectorCode.trim(),
          current_type: currentType,
          power_kw: Number.isNaN(parsedPower) ? null : parsedPower,
        }),
      });
      if (res.status === 401) {
        localStorage.removeItem("ev_admin_token");
        setToken(null);
        setError("Sessiya tugagan, qayta kiring.");
        return;
      }
      if (!res.ok) {
        const errText = await res.text();
        setStationMsg({ type: "err", text: "Xato (" + res.status + "): " + errText });
        return;
      }
      setName("");
      setAddress("");
      setLat("");
      setLng("");
      setStationMsg({ type: "ok", text: "Stansiya muvaffaqiyatli qo'shildi!" });
      await loadAll(token);
    } catch {
      setStationMsg({ type: "err", text: "Backendga ulanib bo'lmadi (127.0.0.1:8000 ishlayaptimi?)." });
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

  if (!token) {
    return (
      <main className="min-h-screen bg-neutral-950 text-white flex items-center justify-center p-6">
        <form onSubmit={handleLogin} className="w-full max-w-md bg-neutral-900 border border-neutral-800 rounded-2xl p-8 space-y-4">
          <h1 className="text-2xl font-bold tracking-tight">EV TASHKENT Admin</h1>
          <p className="text-sm text-neutral-400">Authorized administrators only.</p>
          {error && <div className="text-sm text-red-400 bg-red-950/50 border border-red-900 rounded-lg p-3">{error}</div>}
          <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} placeholder="Admin email" className="w-full px-4 py-2.5 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
          <input type="password" value={password} onChange={(e) => setPassword(e.target.value)} placeholder="Password" className="w-full px-4 py-2.5 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
          <button type="submit" className="w-full py-2.5 rounded-xl bg-white text-black font-semibold text-sm hover:bg-neutral-200 transition">Sign In</button>
        </form>
      </main>
    );
  }

  return (
    <main className="min-h-screen bg-neutral-950 text-white p-6 md:p-10 space-y-8">
      <header className="flex items-center justify-between border-b border-neutral-800 pb-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">EV TASHKENT Admin</h1>
          <p className="text-xs text-neutral-400">Role: {role || "admin"}</p>
        </div>
        <button onClick={() => { localStorage.removeItem("ev_admin_token"); setToken(null); }} className="px-4 py-2 rounded-xl border border-neutral-700 text-sm hover:bg-neutral-900">Sign Out</button>
      </header>

      <section className="grid grid-cols-2 md:grid-cols-4 gap-4">
        {[
          { label: "DAU (Daily Active Users)", value: analytics?.dau ?? 0 },
          { label: "MAU (Monthly Active Users)", value: analytics?.mau ?? 0 },
          { label: "YAU (Yearly Active Users)", value: analytics?.yau ?? 0 },
          { label: "Total Registered Users", value: analytics?.total_registered_users ?? 0 },
        ].map((m) => (
          <div key={m.label} className="bg-neutral-900 border border-neutral-800 rounded-2xl p-5">
            <div className="text-xs text-neutral-400">{m.label}</div>
            <div className="text-3xl font-bold mt-2">{m.value}</div>
          </div>
        ))}
      </section>

      <section className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 flex items-center justify-between gap-4">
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

      <section className="grid md:grid-cols-2 gap-6">
        <form onSubmit={handleCreateStation} className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 space-y-3">
          <h2 className="text-lg font-semibold">Add Verified Station</h2>
          {stationMsg && (
            <div className={stationMsg.type === "ok" ? "text-sm rounded-lg p-3 border text-green-400 bg-green-950/50 border-green-900" : "text-sm rounded-lg p-3 border text-red-400 bg-red-950/50 border-red-900"}>
              {stationMsg.text}
            </div>
          )}
          <input value={name} onChange={(e) => setName(e.target.value)} placeholder="Station name" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
          <input value={address} onChange={(e) => setAddress(e.target.value)} placeholder="Full Tashkent address" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
          <input value={lat} onChange={(e) => setLat(e.target.value)} placeholder="Latitude (e.g. 41.3111)" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
          <input value={lng} onChange={(e) => setLng(e.target.value)} placeholder="Longitude (e.g. 69.2797)" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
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
          <input value={source} onChange={(e) => setSource(e.target.value)} placeholder="Verification source" className="w-full px-3 py-2 rounded-xl bg-neutral-950 border border-neutral-800 text-sm" required />
          <button type="submit" disabled={saving} className="w-full py-2.5 rounded-xl bg-white text-black font-semibold text-sm hover:bg-neutral-200 disabled:opacity-50">
            {saving ? "Saving..." : "Save Verified Station"}
          </button>
        </form>

        <div className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 space-y-3">
          <h2 className="text-lg font-semibold">Stations ({stations.length})</h2>
          {stations.length === 0 ? (
            <p className="text-sm text-neutral-400">No stations added yet.</p>
          ) : (
            <div className="space-y-2 max-h-72 overflow-y-auto">
              {stations.map((s) => (
                <div key={s.id} className="flex items-center justify-between p-3 rounded-xl bg-neutral-950 border border-neutral-800">
                  <div>
                    <div className="font-medium text-sm">{s.name}</div>
                    <div className="text-xs text-neutral-400">{s.address}</div>
                  </div>
                  <button onClick={() => handleDeleteStation(s.id)} className="text-xs text-red-400 hover:underline">Delete</button>
                </div>
              ))}
            </div>
          )}
        </div>
      </section>

      <section className="bg-neutral-900 border border-neutral-800 rounded-2xl p-6 space-y-3">
        <h2 className="text-lg font-semibold">User Reports ({reports.length})</h2>
        {reports.length === 0 ? (
          <p className="text-sm text-neutral-400">No open reports.</p>
        ) : (
          <div className="space-y-2">
            {reports.map((r) => (
              <div key={r.id} className="p-3 rounded-xl bg-neutral-950 border border-neutral-800 text-sm">
                <span className="font-semibold">[{r.report_type}]</span> Station #{r.station_id}: {r.description} ({r.status})
              </div>
            ))}
          </div>
        )}
      </section>
    </main>
  );
}
