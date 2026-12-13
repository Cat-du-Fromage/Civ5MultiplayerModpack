@echo off
rem Pour l auteur du modpack : a relancer apres CHAQUE changement de fichier du modpack.
cd /d "%~dp0"
"%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /target:winexe /optimize+ /win32manifest:app.manifest /out:..\INSTALLER.exe /r:System.Windows.Forms.dll /r:System.Drawing.dll Installateur.cs
if errorlevel 1 (pause & exit /b 1)
echo Calcul de la liste des fichiers...
start /wait "" ..\INSTALLER.exe /liste
