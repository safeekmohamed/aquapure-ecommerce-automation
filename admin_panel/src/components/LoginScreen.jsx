import { useState } from 'react';
import {
  ArrowRight,
  CloudUpload,
  Droplets,
  Eye,
  EyeOff,
  Loader2,
  Lock,
  Mail,
  ShieldCheck,
  Sparkles,
  Zap,
} from 'lucide-react';

const DEMO_EMAIL = 'admin@aquapure.com';
const DEMO_PASS = 'admin123';

export default function LoginScreen({ onLogin, error, busy }) {
  const [email, setEmail] = useState(DEMO_EMAIL);
  const [password, setPassword] = useState(DEMO_PASS);
  const [showPassword, setShowPassword] = useState(false);

  const handleSubmit = (e) => {
    e.preventDefault();
    onLogin({ email: email.trim(), password, isDemoClick: false });
  };

  const handleDemoLogin = () => {
    setEmail(DEMO_EMAIL);
    setPassword(DEMO_PASS);
    onLogin({ email: DEMO_EMAIL, password: DEMO_PASS, isDemoClick: true });
  };

  return (
    <div className="min-h-screen bg-[#F8FAFC] lg:grid lg:grid-cols-12">
      {/* Left Enterprise Brand Panel (#0F172A) */}
      <aside className="relative hidden overflow-hidden bg-[#0F172A] px-12 py-12 text-white lg:col-span-5 lg:flex lg:flex-col lg:justify-between xl:col-span-5">
        <div
          className="pointer-events-none absolute -right-24 -top-24 h-80 w-80 rounded-full opacity-20 blur-3xl"
          style={{ background: 'radial-gradient(circle, #2563EB, transparent)' }}
        />
        <div
          className="pointer-events-none absolute -bottom-24 -left-24 h-80 w-80 rounded-full opacity-15 blur-3xl"
          style={{ background: 'radial-gradient(circle, #38BDF8, transparent)' }}
        />

        <div className="relative flex items-center gap-3">
          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#2563EB] shadow-lg shadow-blue-600/30">
            <Droplets className="h-5 w-5 text-white" />
          </div>
          <div>
            <div className="text-lg font-extrabold tracking-tight text-white">
              AquaPure
            </div>
            <div className="text-xs font-medium text-slate-400">
              Enterprise Admin Console
            </div>
          </div>
        </div>

        <div className="relative my-auto space-y-6">
          <div className="inline-flex items-center gap-2 rounded-full border border-slate-700/80 bg-slate-800/60 px-3 py-1 text-xs font-medium text-blue-300">
            <span className="h-1.5 w-1.5 rounded-full bg-emerald-400" />
            Connected to aquapure-16fa3
          </div>

          <h1 className="text-3xl font-extrabold leading-tight tracking-tight text-white xl:text-4xl">
            Manage catalog, live orders &amp; dealers in one place.
          </h1>
          <p className="max-w-md text-sm leading-relaxed text-slate-400">
            Real-time Firestore command center synchronized directly with the AquaPure
            Mobile App and Cloudinary CDN media pipeline.
          </p>

          <div className="space-y-3 pt-2">
            <FeatureRow
              icon={<CloudUpload className="h-4 w-4 text-sky-400" />}
              title="Direct Cloudinary Upload"
              desc="Zero server storage — instant CDN delivery to mobile catalog."
            />
            <FeatureRow
              icon={<Zap className="h-4 w-4 text-amber-400" />}
              title="Live onSnapshot Streams"
              desc="Orders, dealer approvals & service tickets update instantaneously."
            />
            <FeatureRow
              icon={<ShieldCheck className="h-4 w-4 text-emerald-400" />}
              title="Role-Verified Access"
              desc="Synced with Firebase Auth and Firestore role permissions."
            />
          </div>
        </div>

        <div className="relative flex items-center justify-between border-t border-slate-800/80 pt-6 text-xs text-slate-500">
          <span>AquaPure Water Tech © {new Date().getFullYear()}</span>
          <span className="font-mono text-slate-400">cloud: ehljk2aw</span>
        </div>
      </aside>

      {/* Right Crisp White Login Form Canvas */}
      <main className="flex min-h-screen flex-col items-center justify-center px-5 py-12 sm:px-8 lg:col-span-7">
        <div className="w-full max-w-md">
          {/* Mobile Brand Header */}
          <div className="mb-8 flex items-center gap-3 lg:hidden">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#2563EB] text-white shadow-sm">
              <Droplets className="h-5 w-5" />
            </div>
            <div>
              <div className="text-lg font-extrabold tracking-tight text-slate-900">
                AquaPure Admin
              </div>
              <div className="text-xs text-slate-500">
                Project: aquapure-16fa3
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-[#E2E8F0] bg-white p-7 shadow-elevated sm:p-8">
            <div className="mb-6">
              <h2 className="text-2xl font-extrabold tracking-tight text-slate-900">
                Sign in to Admin Portal
              </h2>
              <p className="mt-1.5 text-sm text-slate-500">
                Use your administrator credentials to access live operations.
              </p>
            </div>

            {error && (
              <div className="mb-5 rounded-xl border border-rose-200 bg-rose-50 px-3.5 py-2.5 text-xs font-medium text-rose-700">
                {error}
              </div>
            )}

            <form onSubmit={handleSubmit} className="space-y-4">
              <div>
                <label
                  htmlFor="admin-email"
                  className="mb-1.5 block text-xs font-semibold text-slate-700"
                >
                  Admin Email
                </label>
                <div className="relative">
                  <Mail className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
                  <input
                    id="admin-email"
                    type="email"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    placeholder="admin@aquapure.com"
                    required
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white py-2.5 pl-9 pr-3 text-sm text-slate-900 outline-none transition placeholder:text-slate-400 focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                  />
                </div>
              </div>

              <div>
                <label
                  htmlFor="admin-password"
                  className="mb-1.5 block text-xs font-semibold text-slate-700"
                >
                  Password
                </label>
                <div className="relative">
                  <Lock className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
                  <input
                    id="admin-password"
                    type={showPassword ? 'text' : 'password'}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder="••••••••"
                    required
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white py-2.5 pl-9 pr-10 text-sm text-slate-900 outline-none transition placeholder:text-slate-400 focus:border-[#2563EB] focus:ring-2 focus:ring-[#2563EB]/15"
                  />
                  <button
                    type="button"
                    onClick={() => setShowPassword((prev) => !prev)}
                    aria-label={showPassword ? 'Hide password' : 'Show password'}
                    className="absolute right-2.5 top-1/2 -translate-y-1/2 rounded p-1 text-slate-400 transition hover:text-slate-600"
                  >
                    {showPassword ? (
                      <EyeOff className="h-4 w-4" />
                    ) : (
                      <Eye className="h-4 w-4" />
                    )}
                  </button>
                </div>
              </div>

              <button
                type="submit"
                disabled={busy}
                className="flex w-full items-center justify-center gap-2 rounded-lg bg-[#2563EB] px-4 py-2.5 text-sm font-semibold text-white shadow-sm transition hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-[#2563EB]/30 disabled:cursor-not-allowed disabled:opacity-60"
              >
                {busy ? (
                  <>
                    <Loader2 className="h-4 w-4 animate-spin" />
                    Signing in...
                  </>
                ) : (
                  <>
                    Sign In
                    <ArrowRight className="h-4 w-4" />
                  </>
                )}
              </button>
            </form>

            <div className="my-5 flex items-center gap-3">
              <div className="h-px flex-1 bg-slate-200" />
              <span className="text-[11px] font-medium uppercase tracking-wider text-slate-400">
                Quick Access
              </span>
              <div className="h-px flex-1 bg-slate-200" />
            </div>

            <button
              type="button"
              onClick={handleDemoLogin}
              disabled={busy}
              className="flex w-full items-center justify-center gap-2 rounded-lg border border-blue-200 bg-blue-50/70 px-4 py-2.5 text-sm font-semibold text-[#2563EB] transition hover:border-blue-300 hover:bg-blue-50 disabled:cursor-not-allowed disabled:opacity-60"
            >
              <Sparkles className="h-4 w-4" />
              One-Click Demo Admin Login
            </button>

            <div className="mt-5 flex items-center justify-between rounded-lg border border-slate-100 bg-slate-50 px-3.5 py-2.5 text-xs text-slate-600">
              <span>Demo credentials</span>
              <span className="font-mono font-semibold text-slate-800">
                admin@aquapure.com / admin123
              </span>
            </div>
          </div>

          <p className="mt-5 text-center text-xs text-slate-400">
            Protected Admin Workspace • Real-time sync with AquaPure Mobile App
          </p>
        </div>
      </main>
    </div>
  );
}

function FeatureRow({ icon, title, desc }) {
  return (
    <div className="flex items-start gap-3 rounded-xl border border-slate-800/80 bg-slate-900/60 p-3.5">
      <div className="mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-slate-800">
        {icon}
      </div>
      <div>
        <div className="text-sm font-semibold text-white">{title}</div>
        <div className="text-xs leading-relaxed text-slate-400">{desc}</div>
      </div>
    </div>
  );
}
