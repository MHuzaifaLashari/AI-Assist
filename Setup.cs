using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;
using System.Drawing;
using System.Diagnostics;
using System.ComponentModel;

class Setup : Form {
    readonly Button install = new Button();
    readonly Label status = new Label();
    readonly CheckBox shortcut = new CheckBox();
    readonly ProgressBar progress = new ProgressBar();
    static readonly string root = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs","AI Assist");
    static readonly string exe = Path.Combine(root,"AI Assist.exe");
    bool busy,done;
    static void Extract(string folder, Action<int> update) {
        Directory.CreateDirectory(folder);
        using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("payload.zip"))
        using (var zip = new ZipArchive(stream,ZipArchiveMode.Read)) {
            int i=0,previous=-1;
            foreach(var entry in zip.Entries) {
                var path=Path.GetFullPath(Path.Combine(folder,entry.FullName));
                if(!path.StartsWith(folder+Path.DirectorySeparatorChar,StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException();
                Directory.CreateDirectory(Path.GetDirectoryName(path));
                if(entry.Name.Length>0) entry.ExtractToFile(path,true);
                int percent=100*(++i)/zip.Entries.Count;
                if(percent!=previous)update(previous=percent);
            }
        }
    }
    static void Link(Environment.SpecialFolder dir) {
        dynamic shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
        dynamic link=shell.CreateShortcut(Path.Combine(Environment.GetFolderPath(dir),"AI Assist.lnk"));
        link.TargetPath=exe;link.WorkingDirectory=root;link.IconLocation=exe+",0";link.Save();
    }
    Setup() {
        Text="AI Assist Setup"; Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        StartPosition=FormStartPosition.CenterScreen; FormBorderStyle=FormBorderStyle.FixedDialog;
        MaximizeBox=false;AutoScaleMode=AutoScaleMode.Dpi;ClientSize=new Size(510,355);
        BackColor=Color.FromArgb(13,32,51); ForeColor=Color.White;Font=new Font("Segoe UI",10);
        var logo=new PictureBox{Image=Icon.ToBitmap(),SizeMode=PictureBoxSizeMode.Zoom};
        logo.SetBounds(30,28,46,46);Controls.Add(logo);
        var title=new Label{Text="AI Assist",Font=new Font("Segoe UI",21,FontStyle.Bold)};
        title.SetBounds(89,29,340,51); Controls.Add(title);
        status.SetBounds(30,95,453,104);Controls.Add(status);
        status.Text="Install for your Windows account\n"+root+"\n\nRequires Microsoft Edge WebView2 Runtime.";
        shortcut.Text="Create a desktop shortcut"; shortcut.Checked=true; shortcut.SetBounds(30,201,435,30);Controls.Add(shortcut);
        progress.SetBounds(30,243,450,6);Controls.Add(progress);
        install.SetBounds(301,276,179,48);install.Text="Install AI Assist";install.FlatStyle=FlatStyle.Flat;
        install.FlatAppearance.BorderSize=0;install.BackColor=Color.FromArgb(97,239,208);install.ForeColor=BackColor;
        install.Click+=Install;Controls.Add(install); AcceptButton=install;
        FormClosing+=(s,e)=>{e.Cancel=busy;};
    }
    void Install(object sender, EventArgs args) {
        if(done){Process.Start(exe);Close();return;}
        if(Process.GetProcessesByName("AI Assist").Length>0){MessageBox.Show("Close AI Assist before installing.");return;}
        busy=true;install.Enabled=shortcut.Enabled=false;status.Text="Installing AI Assist...";
        var worker=new BackgroundWorker{WorkerReportsProgress=true};
        worker.DoWork+=(s,e)=>Extract(root,n=>worker.ReportProgress(n));
        worker.ProgressChanged+=(s,e)=>progress.Value=e.ProgressPercentage;
        worker.RunWorkerCompleted+=(s,e)=>{
            busy=false;install.Enabled=true;
            if(e.Error!=null){status.Text=e.Error.Message;return;}
            try{Link(Environment.SpecialFolder.Programs);if(shortcut.Checked)Link(Environment.SpecialFolder.DesktopDirectory);
                status.Text="Installation complete.\n\nOn first launch, create your local administrator account. Configure WhatsApp separately on this PC.";}
            catch(Exception err){status.Text="Installed. Shortcut error: "+err.Message;}
            done=true;install.Text="Open AI Assist";
        };
        worker.RunWorkerAsync();
    }
    [STAThread] static int Main(string[] args){
        if(args.Length==1 && args[0]=="--verify"){
            var folder=Path.Combine(Path.GetTempPath(),"AssistInstallCheck-"+Guid.NewGuid().ToString("N"));
            Extract(folder,n=>{});
            var test=Process.Start(Path.Combine(folder,"AI Assist.exe"),"--self-test");
            test.WaitForExit();return test.ExitCode;
        }
        Application.EnableVisualStyles();Application.Run(new Setup());return 0;
    }
}
