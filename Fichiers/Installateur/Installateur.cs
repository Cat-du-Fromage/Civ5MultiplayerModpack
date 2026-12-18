// Installateur du modpack multijoueur Civilization V. Compilation : compiler.bat (aucun outil a installer).
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Security.Cryptography;
using System.Security.Principal;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Installateur du modpack multijoueur Civilization V")]
[assembly: AssemblyVersion("1.0.0.0")]
// Active la gestion des chemins de plus de 260 caracteres.
[assembly: System.Runtime.Versioning.TargetFramework(".NETFramework,Version=v4.6.2")]

public class Erreur : Exception { public Erreur(string m) : base(m) { } }

public class Fichier { public string Md5; public long Taille; public string Chemin; }

public static class Moteur
{
    const string LISTE = @"Installateur\fichiers.txt";
    const string EXE = "CivilizationV_DX11.exe";
    const string INI = "GraphicsSettingsDX11.ini";
    const string DLL = "lua51_Win32.dll";
    const string DLL_JEU = "a6ee8cad4856c404c5e5a808968f50d8"; // lua51_Win32.dll fourni par Steam
    const string SAUVE = "_ancien"; // court expres : le chemin ne doit pas depasser celui de Assets\DLC
    static readonly Encoding Latin = Encoding.GetEncoding(28591);

    // ---------- Reperage des dossiers ----------
    public static bool EstJeu(string p)
    {
        try { return !string.IsNullOrEmpty(p) && File.Exists(Path.Combine(p, EXE)) && Directory.Exists(Path.Combine(p, @"Assets\DLC")); }
        catch (ArgumentException) { return false; }
    }

    static string Reg(RegistryHive h, RegistryView v, string cle, string nom)
    {
        try
        {
            using (RegistryKey b = RegistryKey.OpenBaseKey(h, v))
            using (RegistryKey k = b.OpenSubKey(cle)) return k == null ? null : k.GetValue(nom) as string;
        }
        catch (Exception) { return null; }
    }

    public static string TrouverJeu()
    {
        List<string> c = new List<string>(), steam = new List<string>();
        RegistryView[] vues = { RegistryView.Registry64, RegistryView.Registry32 };
        foreach (RegistryView v in vues)
            c.Add(Reg(RegistryHive.LocalMachine, v, @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 8930", "InstallLocation"));
        steam.Add(Reg(RegistryHive.CurrentUser, RegistryView.Default, @"Software\Valve\Steam", "SteamPath"));
        foreach (RegistryView v in vues) steam.Add(Reg(RegistryHive.LocalMachine, v, @"SOFTWARE\Valve\Steam", "InstallPath"));
        foreach (string s in steam.Where(x => !string.IsNullOrEmpty(x)).ToList()) c.AddRange(DepuisSteam(s));
        foreach (DriveInfo d in DriveInfo.GetDrives().Where(x => x.DriveType == DriveType.Fixed && x.IsReady))
            foreach (string s in new[] { @"Program Files (x86)\Steam", @"Program Files\Steam", "Steam", "SteamLibrary", @"Games\Steam", @"Jeux\Steam" })
                c.Add(Commun(d.Name + s));
        string r = c.FirstOrDefault(EstJeu);
        return r == null ? null : Path.GetFullPath(r).TrimEnd('\\');
    }

    static string Commun(string biblio) { return Path.Combine(biblio, @"steamapps\common\Sid Meier's Civilization V"); }

    // Toutes les bibliotheques Steam declarees, meme sur d'autres disques.
    public static List<string> DepuisSteam(string steam)
    {
        List<string> r = new List<string> { Commun(steam.Replace('/', '\\')) };
        try
        {
            string vdf = Path.Combine(steam, @"steamapps\libraryfolders.vdf");
            if (File.Exists(vdf))
                foreach (Match m in Regex.Matches(File.ReadAllText(vdf), "\"(?:path|\\d+)\"\\s+\"([^\"]*\\\\[^\"]*)\""))
                    r.Add(Commun(m.Groups[1].Value.Replace(@"\\", @"\")));
        }
        catch (IOException) { }
        return r;
    }

    public static string TrouverDocs()
    {
        // MyDocuments suit le vrai dossier, y compris deplace ou sous OneDrive.
        return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), @"My Games\Sid Meier's Civilization 5");
    }

    // ---------- Contenu a installer ----------
    public static List<Fichier> LireListe(string src)
    {
        string f = Path.Combine(src, LISTE);
        if (!File.Exists(f))
            throw new Erreur("Le dossier « Fichiers » est introuvable à côté de INSTALLER.exe.\n\nIl faut d'abord extraire le zip EN ENTIER (clic droit sur le zip, « Extraire tout »), puis lancer INSTALLER.exe depuis le dossier extrait, sans le déplacer hors de ce dossier.");
        List<Fichier> l = new List<Fichier>();
        foreach (string s in File.ReadAllLines(f, Encoding.UTF8))
        {
            string[] p = s.Split(new[] { '|' }, 3);
            if (p.Length == 3) l.Add(new Fichier { Md5 = p[0], Taille = long.Parse(p[1]), Chemin = p[2] });
        }
        return l;
    }

    static string Tete(string chemin) { int i = chemin.IndexOf('\\'); return i < 0 ? "" : chemin.Substring(0, i); }

    static bool EstDlc(string chemin) { string t = Tete(chemin); return t != "" && !t.Equals("Text", StringComparison.OrdinalIgnoreCase); }

    static List<string> DossiersDlc(List<Fichier> l) { return l.Where(x => EstDlc(x.Chemin)).Select(x => Tete(x.Chemin)).Distinct().ToList(); }

    public static string NomModpack(string src)
    {
        return DossiersDlc(LireListe(src)).FirstOrDefault(x => x.StartsWith("ZMP_", StringComparison.OrdinalIgnoreCase)) ?? "modpack";
    }

    static string Destination(Fichier f, string jeu, string docs)
    {
        if (EstDlc(f.Chemin)) return Path.Combine(jeu, @"Assets\DLC", f.Chemin);
        if (Tete(f.Chemin) != "") return Path.Combine(docs, f.Chemin);
        if (f.Chemin.EndsWith(".lua", StringComparison.OrdinalIgnoreCase)) return Path.Combine(jeu, @"Assets\Maps", f.Chemin);
        if (f.Chemin.Equals(INI, StringComparison.OrdinalIgnoreCase)) return Path.Combine(docs, f.Chemin);
        return Path.Combine(jeu, f.Chemin);
    }

    // Prefixe Windows pour lire un fichier recu dont le chemin atteint 260 caracteres.
    static string Long(string src, string f)
    {
        string p = Path.Combine(src, f);
        return p.Length < 248 || p.StartsWith(@"\\") ? p : @"\\?\" + p;
    }

    static string Md5(string f)
    {
        using (MD5 m = MD5.Create())
        using (FileStream s = new FileStream(f, FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 20))
            return BitConverter.ToString(m.ComputeHash(s)).Replace("-", "").ToLowerInvariant();
    }

    static bool Pareil(string f, Fichier r) { FileInfo i = new FileInfo(f); return i.Exists && i.Length == r.Taille && Md5(f) == r.Md5; }

    // Reserve a l'auteur du modpack : INSTALLER.exe /liste
    public static int EcrireListe(string src)
    {
        List<string> l = new List<string>();
        IEnumerable<string> dirs = Directory.GetDirectories(src, "ZMP_*").Concat(new[] { "UI_bc1", "VPUI", "Text" }.Select(x => Path.Combine(src, x)));
        if (Directory.GetDirectories(src, "ZMP_*").Length != 1) throw new Erreur("Il doit y avoir exactement un dossier ZMP_... dans le dossier Fichiers.");
        foreach (string d in dirs) l.AddRange(Directory.GetFiles(d, "*", SearchOption.AllDirectories));
        l.AddRange(Directory.GetFiles(src, "*.lua"));
        l.Add(Path.Combine(src, DLL)); l.Add(Path.Combine(src, INI));
        l.Sort(StringComparer.Ordinal);
        File.WriteAllLines(Path.Combine(src, LISTE), l.Select(f => Md5(f) + "|" + new FileInfo(f).Length + "|" + f.Substring(src.Length + 1)), new UTF8Encoding(false));
        return l.Count;
    }

    // ---------- Anciens modpacks ----------
    public static List<string> Anciens(string jeu, List<Fichier> l)
    {
        List<string> neufs = DossiersDlc(l), r = new List<string>();
        foreach (string d in Directory.GetDirectories(Path.Combine(jeu, @"Assets\DLC")))
        {
            string n = Path.GetFileName(d);
            if (n.StartsWith("ZMP_UBERALLES", StringComparison.OrdinalIgnoreCase) || n.Equals("VP_MODPACK", StringComparison.OrdinalIgnoreCase)
                || neufs.Contains(n, StringComparer.OrdinalIgnoreCase) || File.Exists(Path.Combine(d, "MPModsPack.Civ5Pkg"))) r.Add(n);
        }
        return r;
    }

    public static bool JeuOuvert()
    {
        return Process.GetProcesses().Any(p => p.ProcessName.StartsWith("CivilizationV", StringComparison.OrdinalIgnoreCase));
    }

    public static bool PeutEcrire(string jeu)
    {
        foreach (string d in new[] { jeu, Path.Combine(jeu, @"Assets\DLC"), Path.Combine(jeu, @"Assets\Maps") })
        {
            string t = Path.Combine(d, "_test_ecriture_" + Guid.NewGuid().ToString("N"));
            try { File.WriteAllText(t, ""); File.Delete(t); }
            catch (UnauthorizedAccessException) { return false; }
        }
        return true;
    }

    static void Supprimer(string d)
    {
        if (!Directory.Exists(d)) return;
        foreach (string f in Directory.GetFiles(d, "*", SearchOption.AllDirectories)) File.SetAttributes(f, FileAttributes.Normal);
        Directory.Delete(d, true);
    }

    static void Copier(string a, string b)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(b));
        if (File.Exists(b)) File.SetAttributes(b, FileAttributes.Normal);
        File.Copy(a, b, true);
        File.SetAttributes(b, FileAttributes.Normal);
    }

    // ---------- Reglages graphiques ----------
    static string Regler(string ini, string cle, string val)
    {
        return Regex.Replace(ini, @"(?m)^(" + Regex.Escape(cle) + @"[ \t]*=[ \t]*)[^\r\n]*", m => m.Groups[1].Value + val);
    }

    public static string FusionIni(string neuf, string vieux)
    {
        foreach (string k in new[] { "FullScreen", "FSResID", "WindowResX", "WindowResY", "WaitForVSync" })
        {
            Match m = Regex.Match(vieux, @"(?m)^" + k + @"[ \t]*=[ \t]*(-?\d+)");
            if (m.Success) neuf = Regler(neuf, k, m.Groups[1].Value);
        }
        return neuf;
    }

    static void InstallerIni(string src, string docs, bool conseilles, Action<string> log)
    {
        string d = Path.Combine(docs, INI), neuf = File.ReadAllText(Path.Combine(src, INI), Latin);
        if (!File.Exists(d))
        {
            File.WriteAllText(d, neuf, Latin);
            log("Réglages graphiques installés (fenêtre 1440 x 900 : règle ta résolution dans le jeu)");
            return;
        }
        string vieux = File.ReadAllText(d, Latin), res;
        if (conseilles) res = FusionIni(neuf, vieux);
        else if (Regex.IsMatch(vieux, @"(?m)^Terrain64Chunks[ \t]*=")) res = Regler(vieux, "Terrain64Chunks", "16");
        else { res = FusionIni(neuf, vieux); log("Ancien fichier graphique incomplet : remplacé"); }
        if (res != vieux)
        {
            string b = d + ".avant_installation";
            if (!File.Exists(b)) File.Copy(d, b);
            File.SetAttributes(d, FileAttributes.Normal);
            File.WriteAllText(d, res, Latin);
        }
        log(conseilles ? "Réglages graphiques conseillés installés, ta résolution est gardée" : "Tes réglages graphiques sont gardés (seul Terrain64Chunks = 16 est imposé)");
    }

    // ---------- Installation ----------
    public static void Installer(string src, string jeu, string docs, bool conseilles, Action<string> log, Action<int> pct)
    {
        if (!EstJeu(jeu)) throw new Erreur("Ce dossier n'est pas celui de Civilization V :\n" + jeu);
        if (JeuOuvert()) throw new Erreur("Civilization V est ouvert. Ferme le jeu, puis recommence.");
        List<Fichier> l = LireListe(src);
        long total = Math.Max(1, l.Sum(x => x.Taille)), fait = 0;

        // Le jeu lui-meme ne sait pas lire un chemin de 260 caracteres ou plus.
        int trop = l.Max(x => Destination(x, jeu, docs).Length) - 259;
        if (trop > 0) throw new Erreur("Le dossier du jeu est trop long de " + trop + " caractère(s) : Windows ne pourrait pas lire tous les fichiers du modpack.\n\nDéplace le jeu dans une bibliothèque Steam au nom plus court. Rien n'a été modifié.");

        // Rien n'est touche chez le joueur tant que les fichiers recus ne sont pas complets.
        log("Vérification des " + l.Count + " fichiers reçus…");
        List<string> mauvais = new List<string>();
        foreach (Fichier f in l)
        {
            string s = Long(src, f.Chemin);
            if (!Pareil(s, f)) mauvais.Add(f.Chemin);
            fait += f.Taille; pct((int)(fait * 30 / total));
        }
        if (mauvais.Count > 0)
            throw new Erreur(mauvais.Count + " fichier(s) reçu(s) manquant(s) ou abîmé(s), par exemple :\n" + string.Join("\n", mauvais.Take(3))
                + "\n\nRien n'a été modifié. Extrais de nouveau le zip dans un dossier court, par exemple C:\\Civ5, puis relance INSTALLER.exe.");

        string dlc = Path.Combine(jeu, @"Assets\DLC"), racine = Path.Combine(jeu, SAUVE), sauve;
        int num = 1;
        do sauve = Path.Combine(racine, (num++).ToString()); while (Directory.Exists(sauve));
        DriveInfo disque = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(jeu)));
        if (disque.AvailableFreeSpace < total + (200L << 20))
            throw new Erreur("Pas assez de place sur le disque " + disque.Name + " : il faut " + ((total >> 20) + 200) + " Mo libres. Rien n'a été modifié.");
        Directory.CreateDirectory(docs);

        List<string> neufs = DossiersDlc(l), deplaces = new List<string>();
        bool entame = false;
        try
        {
            foreach (string n in Anciens(jeu, l))
            {
                Directory.CreateDirectory(sauve);
                Directory.Move(Path.Combine(dlc, n), Path.Combine(sauve, n));
                deplaces.Add(n);
            }
            entame = true;
            log("Copie du modpack et de l'interface…");
            fait = 0;
            foreach (Fichier f in l.Where(x => EstDlc(x.Chemin)))
            {
                Copier(Long(src, f.Chemin), Destination(f, jeu, docs));
                fait += f.Taille; pct(30 + (int)(fait * 40 / total));
            }
            log("Contrôle de la copie…");
            fait = 0;
            foreach (Fichier f in l.Where(x => EstDlc(x.Chemin)))
            {
                if (!Pareil(Destination(f, jeu, docs), f)) throw new Erreur("Fichier mal copié : " + f.Chemin);
                fait += f.Taille; pct(70 + (int)(fait * 25 / total));
            }
        }
        catch (Exception)
        {
            log("Problème : remise en place de l'ancien modpack…");
            if (entame) foreach (string n in neufs) Supprimer(Path.Combine(dlc, n));
            foreach (string n in deplaces) Directory.Move(Path.Combine(sauve, n), Path.Combine(dlc, n));
            if (Directory.Exists(sauve)) Directory.Delete(sauve);
            if (Directory.Exists(racine) && Directory.GetFileSystemEntries(racine).Length == 0) Directory.Delete(racine);
            throw;
        }
        log("OK  Assets\\DLC : " + string.Join(", ", neufs));

        foreach (Fichier f in l.Where(x => !EstDlc(x.Chemin) && !x.Chemin.Equals(INI, StringComparison.OrdinalIgnoreCase)))
        {
            string d = Destination(f, jeu, docs);
            if (f.Chemin.Equals(DLL, StringComparison.OrdinalIgnoreCase) && File.Exists(d) && !Pareil(d, f) && !File.Exists(d + ".original")) File.Copy(d, d + ".original");
            Copier(Path.Combine(src, f.Chemin), d);
            if (!Pareil(d, f)) throw new Erreur("Fichier mal copié : " + d);
            log("OK  " + (d.StartsWith(jeu) ? d.Substring(jeu.Length + 1) : @"Documents\…\" + d.Substring(docs.Length + 1)));
        }
        string perime = Path.Combine(docs, @"Text\Continental_Drift_text_en_us.xml");
        if (File.Exists(perime)) { File.SetAttributes(perime, FileAttributes.Normal); File.Delete(perime); }
        InstallerIni(src, docs, conseilles, log);
        pct(97);

        ViderCache(docs, log);
        if (deplaces.Count > 0) log("Ancien modpack supprimé : " + string.Join(", ", deplaces));
        try { Supprimer(racine); }
        catch (Exception) { log("À supprimer à la main : " + racine); }
        pct(100);
        log("TERMINÉ : " + l.Count + " fichiers installés et contrôlés.");
    }

    static void ViderCache(string docs, Action<string> log)
    {
        string cache = Path.Combine(docs, "cache");
        if (Directory.Exists(cache))
        {
            foreach (string d in Directory.GetDirectories(cache)) Supprimer(d);
            foreach (string f in Directory.GetFiles(cache)) Effacer(f);
        }
        log("OK  Cache vidé");
    }

    // ---------- Desinstallation ----------
    static void Effacer(string f) { File.SetAttributes(f, FileAttributes.Normal); File.Delete(f); }

    static bool EstDll(Fichier f) { return f.Chemin.Equals(DLL, StringComparison.OrdinalIgnoreCase); }

    // Dossiers de ce modpack (toutes versions). Les modpacks d'autres auteurs ne sont pas touches.
    public static List<string> DossiersADesinstaller(string jeu, List<Fichier> l)
    {
        List<string> neufs = DossiersDlc(l);
        return Directory.GetDirectories(Path.Combine(jeu, @"Assets\DLC")).Select(d => Path.GetFileName(d))
            .Where(n => n.StartsWith("ZMP_UBERALLES", StringComparison.OrdinalIgnoreCase) || neufs.Contains(n, StringComparer.OrdinalIgnoreCase)).ToList();
    }

    // Fichiers isoles (cartes et textes) poses par l'installateur.
    public static List<string> FichiersADesinstaller(string jeu, string docs, List<Fichier> l)
    {
        return l.Where(x => !EstDlc(x.Chemin) && !EstDll(x) && !x.Chemin.Equals(INI, StringComparison.OrdinalIgnoreCase))
            .Select(x => Destination(x, jeu, docs)).Where(x => File.Exists(x)).ToList();
    }

    public static bool EstInstalle(string jeu, string docs, List<Fichier> l)
    {
        return DossiersADesinstaller(jeu, l).Count > 0 || FichiersADesinstaller(jeu, docs, l).Count > 0
            || File.Exists(Path.Combine(jeu, DLL + ".original")) || l.Where(EstDll).Any(x => Pareil(Path.Combine(jeu, DLL), x));
    }

    public static void Desinstaller(string src, string jeu, string docs, Action<string> log, Action<int> pct)
    {
        if (!EstJeu(jeu)) throw new Erreur("Ce dossier n'est pas celui de Civilization V :\n" + jeu);
        if (JeuOuvert()) throw new Erreur("Civilization V est ouvert. Ferme le jeu, puis recommence.");
        List<Fichier> l = LireListe(src);
        List<string> dossiers = DossiersADesinstaller(jeu, l);
        int fait = 0;
        foreach (string n in dossiers)
        {
            log("Suppression de " + n + "…");
            Supprimer(Path.Combine(jeu, @"Assets\DLC", n));
            log("OK  Supprimé : Assets\\DLC\\" + n);
            pct(80 * ++fait / dossiers.Count);
        }
        foreach (string f in FichiersADesinstaller(jeu, docs, l)) { Effacer(f); log("OK  Supprimé : " + Path.GetFileName(f)); }
        pct(85);

        // Remet le lua51_Win32.dll d'origine, sauf si Steam l'a deja remis.
        string dll = Path.Combine(jeu, DLL), orig = dll + ".original";
        bool notre = l.Where(EstDll).Any(x => Pareil(dll, x));
        if (File.Exists(orig))
        {
            if (notre || !File.Exists(dll)) { Copier(orig, dll); log("OK  " + DLL + " d'origine remis"); }
            Effacer(orig);
        }
        if (!File.Exists(dll) || Md5(dll) != DLL_JEU)
            log("À FAIRE : " + DLL + " n'est pas celui du jeu d'origine. Dans Steam : clic droit sur Civilization V, Propriétés, Fichiers installés, « Vérifier l'intégrité ».");

        string ini = Path.Combine(docs, INI), avant = ini + ".avant_installation";
        if (File.Exists(avant)) { Copier(avant, ini); Effacer(avant); log("OK  Tes anciens réglages graphiques sont remis"); }
        else log("Réglages graphiques laissés comme ils sont");
        pct(90);
        ViderCache(docs, log);
        Supprimer(Path.Combine(jeu, SAUVE));
        pct(100);
        log("TERMINÉ : le modpack est désinstallé. Tes sauvegardes sont gardées.");
    }
}

public class Fenetre : Form
{
    readonly string src;
    readonly TextBox jeu = new TextBox(), docs = new TextBox(), journal = new TextBox();
    readonly CheckBox graph = new CheckBox();
    readonly Button go = new Button(), b1 = new Button(), b2 = new Button(), non = new Button();
    readonly ProgressBar barre = new ProgressBar();
    bool occupe;

    public Fenetre(string src, string j, string d, bool conseilles)
    {
        this.src = src;
        AutoScaleDimensions = new SizeF(96, 96); AutoScaleMode = AutoScaleMode.Dpi;
        Font = new Font("Segoe UI", 10); BackColor = Color.White; ClientSize = new Size(760, 560);
        FormBorderStyle = FormBorderStyle.FixedSingle; MaximizeBox = false; StartPosition = FormStartPosition.CenterScreen;
        string nom; try { nom = Moteur.NomModpack(src); } catch (Erreur) { nom = "modpack"; }
        Text = "Installateur - " + nom;
        Label t = new Label { Text = "Installer " + nom, Font = new Font("Segoe UI", 18, FontStyle.Bold), ForeColor = Color.White, BackColor = Color.FromArgb(24, 33, 47), TextAlign = ContentAlignment.MiddleLeft, Padding = new Padding(16, 0, 0, 0) };
        t.SetBounds(0, 0, 760, 64); Controls.Add(t);
        Ligne("Dossier du jeu", 80, jeu, b1, j); Ligne("Dossier Documents du jeu", 146, docs, b2, d);
        graph.Text = "Installer les réglages graphiques conseillés (ta résolution est gardée)"; graph.Checked = conseilles; graph.SetBounds(20, 212, 720, 26); Controls.Add(graph);
        go.Text = "INSTALLER"; go.Font = new Font("Segoe UI", 15, FontStyle.Bold); go.BackColor = Color.FromArgb(23, 105, 210); go.ForeColor = Color.White; go.FlatStyle = FlatStyle.Flat;
        go.SetBounds(20, 250, 530, 54); go.Click += delegate { Lancer(true); }; Controls.Add(go);
        non.Text = "DÉSINSTALLER"; non.Font = new Font("Segoe UI", 11, FontStyle.Bold); non.BackColor = Color.White; non.ForeColor = Color.FromArgb(176, 42, 48); non.FlatStyle = FlatStyle.Flat;
        non.SetBounds(560, 250, 180, 54); non.Click += delegate { Retirer(true); }; Controls.Add(non);
        barre.SetBounds(20, 314, 720, 20); Controls.Add(barre);
        journal.Multiline = true; journal.ReadOnly = true; journal.ScrollBars = ScrollBars.Vertical; journal.BackColor = Color.FromArgb(243, 245, 248); journal.TabStop = false;
        journal.SetBounds(20, 344, 720, 198); Controls.Add(journal);
        Ecrire(Moteur.EstJeu(j) ? "Civilization V trouvé. Ferme le jeu, puis clique sur INSTALLER." : "Civilization V n'a pas été trouvé tout seul : clique sur « Parcourir » et choisis le dossier qui contient CivilizationV_DX11.exe.");
        FormClosing += delegate(object o, FormClosingEventArgs e) { if (occupe) { e.Cancel = true; MessageBox.Show(this, "Attends la fin.", Text); } };
    }

    void Ligne(string nom, int y, TextBox t, Button b, string v)
    {
        Label l = new Label { Text = nom, Font = new Font("Segoe UI", 10, FontStyle.Bold) };
        l.SetBounds(20, y, 600, 24); Controls.Add(l);
        t.Text = v ?? ""; t.ReadOnly = true; t.BackColor = Color.White; t.SetBounds(20, y + 26, 600, 28); Controls.Add(t);
        b.Text = "Parcourir…"; b.SetBounds(630, y + 25, 110, 29); Controls.Add(b);
        b.Click += delegate
        {
            using (FolderBrowserDialog f = new FolderBrowserDialog { Description = nom, SelectedPath = t.Text })
                if (f.ShowDialog(this) == DialogResult.OK) t.Text = f.SelectedPath;
        };
    }

    void Ecrire(string s) { if (InvokeRequired) BeginInvoke((Action)(() => Ecrire(s))); else journal.AppendText(s + "\r\n"); }
    void Avancer(int v) { if (InvokeRequired) BeginInvoke((Action)(() => Avancer(v))); else barre.Value = Math.Max(0, Math.Min(100, v)); }
    void Alerte(string s) { MessageBox.Show(this, s, Text, MessageBoxButtons.OK, MessageBoxIcon.Warning); }

    public void Lancer(bool demander)
    {
        string j = jeu.Text, d = docs.Text; bool g = graph.Checked;
        try
        {
            if (!Moteur.EstJeu(j)) { Alerte("Choisis d'abord le dossier du jeu : celui qui contient CivilizationV_DX11.exe."); return; }
            if (d == "") { Alerte("Choisis d'abord le dossier Documents du jeu."); return; }
            if (Moteur.JeuOuvert()) { Alerte("Civilization V est ouvert. Ferme le jeu, puis recommence."); return; }
            List<string> a = Moteur.Anciens(j, Moteur.LireListe(src));
            if (demander && a.Count > 0 && MessageBox.Show(this, "Ces anciens dossiers de mods vont être SUPPRIMÉS et remplacés :\n\n   " + string.Join("\n   ", a) + "\n\nTes sauvegardes ne sont pas touchées. Continuer ?", Text, MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
            if (!Moteur.PeutEcrire(j))
            {
                Elever(j, d, "/go" + (g ? "" : " /sansgraph"));
                return;
            }
        }
        catch (Exception e) { Alerte(e.Message); return; }
        Travail(go, "Installation en cours…", () => Moteur.Installer(src, j, d, g, Ecrire, Avancer), "INSTALLÉ",
            "Installation terminée.\n\nLance le jeu en DirectX 11.\n\nSi tu fais une « vérification des fichiers du jeu » dans Steam, relance ensuite INSTALLER.exe.");
    }

    public void Retirer(bool demander)
    {
        string j = jeu.Text, d = docs.Text;
        try
        {
            if (!Moteur.EstJeu(j)) { Alerte("Choisis d'abord le dossier du jeu : celui qui contient CivilizationV_DX11.exe."); return; }
            if (d == "") { Alerte("Choisis d'abord le dossier Documents du jeu."); return; }
            if (Moteur.JeuOuvert()) { Alerte("Civilization V est ouvert. Ferme le jeu, puis recommence."); return; }
            List<Fichier> l = Moteur.LireListe(src);
            if (!Moteur.EstInstalle(j, d, l)) { MessageBox.Show(this, "Le modpack n'est pas installé : il n'y a rien à supprimer.", Text, MessageBoxButtons.OK, MessageBoxIcon.Information); return; }
            List<string> a = Moteur.DossiersADesinstaller(j, l).Concat(Moteur.FichiersADesinstaller(j, d, l).Select(x => Path.GetFileName(x))).ToList();
            if (demander && MessageBox.Show(this, "Ces dossiers et fichiers vont être SUPPRIMÉS :\n\n   " + string.Join("\n   ", a) + "\n\nLes fichiers d'origine du jeu sont remis et le cache est vidé. Tes sauvegardes ne sont pas touchées. Continuer ?", Text, MessageBoxButtons.YesNo, MessageBoxIcon.Warning, MessageBoxDefaultButton.Button2) != DialogResult.Yes) return;
            if (!Moteur.PeutEcrire(j)) { Elever(j, d, "/desinstaller /go"); return; }
        }
        catch (Exception e) { Alerte(e.Message); return; }
        Travail(non, "En cours…", () => Moteur.Desinstaller(src, j, d, Ecrire, Avancer), "DÉSINSTALLÉ",
            "Le modpack est désinstallé.\n\nTes sauvegardes sont gardées.\n\nSi la fenêtre affiche une ligne « À FAIRE », suis-la avant de jouer.");
    }

    void Elever(string j, string d, string options)
    {
        if (Programme.Admin()) { Alerte("Impossible d'écrire dans le dossier du jeu :\n" + j); return; }
        try
        {
            Process.Start(new ProcessStartInfo(Application.ExecutablePath, "\"/jeu=" + j.TrimEnd('\\') + "\" \"/docs=" + d.TrimEnd('\\') + "\" " + options) { Verb = "runas", UseShellExecute = true });
            Close();
        }
        catch (System.ComponentModel.Win32Exception) { Alerte("Windows doit autoriser la modification du dossier du jeu. Recommence et clique sur « Oui »."); }
    }

    void Activer(bool v) { occupe = !v; go.Enabled = non.Enabled = b1.Enabled = b2.Enabled = graph.Enabled = v; }

    void Travail(Button b, string pendant, Action action, string fini, string message)
    {
        Activer(false); go.Text = "INSTALLER"; non.Text = "DÉSINSTALLER"; go.BackColor = Color.FromArgb(23, 105, 210);
        b.Text = pendant; journal.Clear();
        new Thread(() =>
        {
            string err = null;
            try { action(); }
            catch (Exception e) { err = e.Message; }
            BeginInvoke((Action)(() =>
            {
                Activer(true);
                if (err == null)
                {
                    b.Text = fini; if (b == go) go.BackColor = Color.FromArgb(22, 131, 59);
                    MessageBox.Show(this, message, Text, MessageBoxButtons.OK, MessageBoxIcon.Information);
                }
                else { b.Text = "RÉESSAYER"; Ecrire("ÉCHEC : " + err.Replace("\n", "\r\n")); Alerte(err); }
            }));
        }) { IsBackground = false }.Start();
    }
}

public static class Programme
{
    public static bool Admin() { return new WindowsPrincipal(WindowsIdentity.GetCurrent()).IsInRole(WindowsBuiltInRole.Administrator); }

    [STAThread]
    public static int Main(string[] args)
    {
        string src = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Fichiers"), jeu = null, docs = null, journal = null;
        bool go = false, graph = true, liste = false, retirer = false;
        foreach (string a in args)
        {
            if (a.StartsWith("/jeu=")) jeu = a.Substring(5);
            else if (a.StartsWith("/docs=")) docs = a.Substring(6);
            else if (a.StartsWith("/journal=")) journal = a.Substring(9); // installation sans fenetre, pour les tests
            else if (a == "/go") go = true;
            else if (a == "/sansgraph") graph = false;
            else if (a == "/desinstaller") retirer = true;
            else if (a == "/liste") liste = true;
        }
        if (liste)
        {
            try { Moteur.EcrireListe(src); return 0; }
            catch (Exception e) { MessageBox.Show(e.Message); return 1; }
        }
        if (!Directory.Exists(src)) { MessageBox.Show("Le dossier « Fichiers » est introuvable à côté de INSTALLER.exe.\n\nExtrais d'abord le zip EN ENTIER (clic droit sur le zip, « Extraire tout »), puis lance INSTALLER.exe depuis le dossier extrait.", "Installateur", MessageBoxButtons.OK, MessageBoxIcon.Warning); return 1; }
        jeu = jeu ?? Moteur.TrouverJeu(); docs = docs ?? Moteur.TrouverDocs();
        if (journal != null)
        {
            using (StreamWriter w = new StreamWriter(journal, false, new UTF8Encoding(false)))
            {
                w.WriteLine("JEU  " + jeu); w.WriteLine("DOCS " + docs);
                if (!go) return 0;
                try
                {
                    if (retirer) Moteur.Desinstaller(src, jeu, docs, w.WriteLine, delegate { });
                    else Moteur.Installer(src, jeu, docs, graph, w.WriteLine, delegate { });
                    return 0;
                }
                catch (Exception e) { w.WriteLine("ECHEC " + e.Message); return 1; }
            }
        }
        Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
        Fenetre f = new Fenetre(src, jeu, docs, graph);
        if (go) f.Shown += delegate { if (retirer) f.Retirer(false); else f.Lancer(false); };
        Application.Run(f);
        return 0;
    }
}
