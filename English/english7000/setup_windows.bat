@echo off
chcp 65001 >nul
echo ============================================
echo  English 7000 - Windows Build Script
echo ============================================
echo.

:: ── 1. 確認 Flutter 已安裝 ────────────────────────────────
flutter --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 找不到 Flutter，請先安裝 Flutter SDK。
    echo         下載網址：https://docs.flutter.dev/get-started/install/windows
    echo.
    pause
    exit /b 1
)

echo [OK] Flutter 已安裝
flutter --version
echo.

:: ── 2. 啟用 Windows 桌面支援 ─────────────────────────────
echo [1/5] 啟用 Windows 桌面支援...
flutter config --enable-windows-desktop
echo.

:: ── 3. 取得套件依賴 ──────────────────────────────────────
echo [2/5] 取得套件依賴 (flutter pub get)...
flutter pub get
if errorlevel 1 (
    echo [ERROR] flutter pub get 失敗，請確認網路連線。
    pause
    exit /b 1
)
echo.

:: ── 4. 新增 Windows 平台支援 ─────────────────────────────
echo [3/5] 新增 Windows 平台支援...
flutter create --platforms=windows .
if errorlevel 1 (
    echo [ERROR] 無法建立 Windows 平台，請確認 Flutter 版本 >= 3.0。
    pause
    exit /b 1
)
echo.

:: ── 5. 再次 pub get（確保 Windows 外掛已正確產生）─────────
echo [4/5] 更新套件（Windows 外掛產生後）...
flutter pub get
echo.

:: ── 6. 建置 Release 版本 ─────────────────────────────────
echo [5/5] 建置 Windows Release 版本...
flutter build windows --release
if errorlevel 1 (
    echo [ERROR] 建置失敗，請查看上方錯誤訊息。
    pause
    exit /b 1
)

echo.
echo ============================================
echo  建置成功！
echo ============================================
echo.
echo  執行檔位置：
echo  build\windows\x64\runner\Release\english7000.exe
echo.
echo  將整個 Release 資料夾複製給其他人即可使用
echo  （不要只複製 .exe，需包含所有 .dll 和 data 資料夾）
echo.
pause
