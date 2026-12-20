using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Threading;
using System.Windows.Forms;

namespace FX_TCP.Class
{
    /// <summary>
    /// Server-first startup pattern: Starts all TCP servers BEFORE UI loads.
    /// This ensures devices can connect immediately when application starts.
    /// </summary>
    public static class ServerBootstrapper
    {
        // Cached server form instances (created but not shown)
        private static frm6062 _server6062;
        private static frm6063 _server6063;
        private static frm6066 _server6066;

        // Startup status tracking
        private static bool _server6062Ready = false;
        private static bool _server6063Ready = false;
        private static bool _server6066Ready = false;

        /// <summary>
        /// Starts active TCP servers on background threads.
        /// Port 6062 (T366) is DISABLED - not in use.
        /// Only starts ports 6063 (T711L) and 6066 (VT200L).
        /// Blocks until all servers are listening (max 5 seconds timeout).
        /// </summary>
        public static void StartAllServers()
        {
            var sw = Stopwatch.StartNew();
            
            // Log to file (not UI - no UI exists yet!)
            AuditLog.auditLog("ServerBootstrapper: Starting TCP servers (6063, 6066)...", "BOOTSTRAP");

            // Create server forms (but don't show them)
            // Port 6062 DISABLED - not in use
            _server6062 = null;
            _server6063 = new frm6063();
            _server6066 = new frm6066();

            // Start servers on background threads
            var thread6063 = new Thread(() => {
                try {
                    _server6063.StartServerWithoutUI();
                    _server6063Ready = true;
                    AuditLog.auditLog("Port 6063 (T711L) ready", "BOOTSTRAP");
                }
                catch (Exception ex) {
                    AuditLog.auditLog("Port 6063 FAILED: " + ex.Message, "BOOTSTRAP_ERR");
                }
            }) { IsBackground = true, Name = "Boot-6063" };

            var thread6066 = new Thread(() => {
                try {
                    _server6066.StartServerWithoutUI();
                    _server6066Ready = true;
                    AuditLog.auditLog("Port 6066 (VT200L) ready", "BOOTSTRAP");
                }
                catch (Exception ex) {
                    AuditLog.auditLog("Port 6066 FAILED: " + ex.Message, "BOOTSTRAP_ERR");
                }
            }) { IsBackground = true, Name = "Boot-6066" };

            // Port 6062 marked as ready (disabled)
            _server6062Ready = true;

            thread6063.Start();
            thread6066.Start();

            // Wait for active servers (timeout 5 seconds)
            int attempts = 0;
            const int maxAttempts = 50; // 50 * 100ms = 5 seconds
            
            while ((!_server6063Ready || !_server6066Ready) && attempts < maxAttempts)
            {
                Thread.Sleep(100);
                attempts++;
            }

            sw.Stop();

            string status = string.Format(
                "Servers started in {0}ms | 6063:{1} | 6066:{2} | 6062:DISABLED",
                sw.ElapsedMilliseconds,
                _server6063Ready ? "OK" : "FAIL",
                _server6066Ready ? "OK" : "FAIL"
            );

            AuditLog.auditLog(status, "BOOTSTRAP");

            if (!_server6063Ready || !_server6066Ready)
            {
                MessageBox.Show(
                    status + "\n\nSome servers failed to start. Check AuditLog for details.",
                    "Server Startup Warning",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Warning
                );
            }
        }

        /// <summary>
        /// Shows the pre-started server forms as MDI children.
        /// Call this from MDIParent1_Load instead of creating new instances.
        /// Port 6062 is disabled (not shown).
        /// </summary>
        public static void ShowServerForms(MDIParent1 parent)
        {
            // Port 6062 DISABLED - not in use
            // if (_server6062 != null) { ... }

            if (_server6063 != null)
            {
                _server6063.MdiParent = parent;
                _server6063.Show();
            }

            if (_server6066 != null)
            {
                _server6066.MdiParent = parent;
                _server6066.Show();
            }
        }

        /// <summary>
        /// Returns cached server instances (for menu reopening if closed)
        /// </summary>
        public static frm6062 GetServer6062() => _server6062;
        public static frm6063 GetServer6063() => _server6063;
        public static frm6066 GetServer6066() => _server6066;
    }
}
