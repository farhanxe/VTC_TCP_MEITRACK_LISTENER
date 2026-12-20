using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using System.Windows.Forms;
using FX_TCP.Class;

namespace FX_TCP
{
    static class Program
    {
        /// <summary>
        /// The main entry point for the application.
        /// CRITICAL: TCP servers start BEFORE UI for immediate device connectivity.
        /// </summary>
        [STAThread]
        static void Main()
        {
            try
            {
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                
                // ═══════════════════════════════════════════════════════════════
                //  START TCP SERVERS FIRST (before showing UI)
                //  This ensures devices can connect immediately when app starts.
                // ═══════════════════════════════════════════════════════════════
                ServerBootstrapper.StartAllServers();
                
                // Now show the UI (servers already listening)
                Application.Run(new MDIParent1());
            }
            catch (Exception ex)
            {              
                #region AuditLog
                AuditLog.auditLog(ex.Message, "0000");
                #endregion

                MessageBox.Show(ex.Message, "Main Err : " + System.DateTime.Now.ToString(), MessageBoxButtons.OK, MessageBoxIcon.Error);


            }

        }
    }
}
