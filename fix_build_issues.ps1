Write-Host "========================================" -ForegroundColor Cyan
Write-Host "QRide Build Issues Fix Script (PowerShell)" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# Step 1: Stop Flutter and related processes
Write-Host "Step 1: Stopping Flutter and Dart processes..." -ForegroundColor Yellow
$processes = @('flutter', 'dart', 'java', 'gradle')
foreach ($process in $processes) {
    try {
        Get-Process -Name $process -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Write-Host "Stopped $process processes" -ForegroundColor Green
    }
    catch {
        Write-Host "No $process processes found" -ForegroundColor Gray
    }
}

# Step 2: Wait for processes to fully stop
Write-Host "Step 2: Waiting for processes to fully stop..." -ForegroundColor Yellow
Start-Sleep -Seconds 3

# Step 3: Remove build directories with force
Write-Host "Step 3: Removing build directories..." -ForegroundColor Yellow
$dirsToRemove = @('build', '.dart_tool', 'android\build', 'android\app\build')

foreach ($dir in $dirsToRemove) {
    if (Test-Path $dir) {
        Write-Host "Removing $dir..." -ForegroundColor Green
        try {
            Remove-Item -Path $dir -Recurse -Force -ErrorAction Stop
            Write-Host "$dir removed successfully" -ForegroundColor Green
        }
        catch {
            Write-Host "Some files in $dir are locked. Trying alternative method..." -ForegroundColor Yellow
            try {
                # Try to remove with more aggressive approach
                Get-ChildItem -Path $dir -Recurse -Force | Remove-Item -Force -Recurse -ErrorAction SilentlyContinue
                Remove-Item -Path $dir -Force -ErrorAction SilentlyContinue
            }
            catch {
                Write-Host "Warning: Could not remove all files in $dir. Some files may still be locked." -ForegroundColor Red
            }
        }
    }
    else {
        Write-Host "$dir does not exist, skipping..." -ForegroundColor Gray
    }
}

# Step 4: Clear Gradle caches
Write-Host "Step 4: Clearing Gradle caches..." -ForegroundColor Yellow
$gradleCache = "$env:USERPROFILE\.gradle\caches"
if (Test-Path $gradleCache) {
    try {
        Remove-Item -Path $gradleCache -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "Gradle caches cleared" -ForegroundColor Green
    }
    catch {
        Write-Host "Warning: Could not clear all Gradle caches" -ForegroundColor Yellow
    }
}

# Step 5: Set JAVA_HOME if not set
Write-Host "Step 5: Checking JAVA_HOME..." -ForegroundColor Yellow
if (-not $env:JAVA_HOME) {
    Write-Host "JAVA_HOME is not set. Attempting to find Java installation..." -ForegroundColor Yellow
    
    $javaPaths = @(
        "C:\Program Files\Android\Android Studio\jbr",
        "C:\Program Files\Android\Android Studio\jre",
        "$env:LOCALAPPDATA\Android\Sdk\jdk\*"
    )
    
    foreach ($path in $javaPaths) {
        $expandedPaths = Get-ChildItem -Path $path -Directory -ErrorAction SilentlyContinue
        if ($expandedPaths) {
            $javaPath = $expandedPaths[0].FullName
            $env:JAVA_HOME = $javaPath
            Write-Host "JAVA_HOME set to: $javaPath" -ForegroundColor Green
            [Environment]::SetEnvironmentVariable("JAVA_HOME", $javaPath, "User")
            break
        }
    }
    
    if (-not $env:JAVA_HOME) {
        Write-Host "Warning: Could not find Java installation automatically" -ForegroundColor Red
        Write-Host "Please install Android Studio or set JAVA_HOME manually" -ForegroundColor Red
    }
}
else {
    Write-Host "JAVA_HOME is already set to: $env:JAVA_HOME" -ForegroundColor Green
}

# Step 6: Run Flutter doctor
Write-Host "Step 6: Running Flutter doctor..." -ForegroundColor Yellow
try {
    flutter doctor
}
catch {
    Write-Host "Error running Flutter doctor. Please check your Flutter installation." -ForegroundColor Red
}

# Step 7: Get Flutter dependencies
Write-Host "Step 7: Getting Flutter dependencies..." -ForegroundColor Yellow
try {
    flutter pub get
    Write-Host "Dependencies retrieved successfully" -ForegroundColor Green
}
catch {
    Write-Host "Error getting Flutter dependencies" -ForegroundColor Red
}

# Step 8: Run Flutter clean
Write-Host "Step 8: Running Flutter clean..." -ForegroundColor Yellow
try {
    flutter clean
    Write-Host "Flutter clean completed successfully" -ForegroundColor Green
}
catch {
    Write-Host "Error running Flutter clean" -ForegroundColor Red
}

# Step 9: Test build
Write-Host "Step 9: Testing build..." -ForegroundColor Yellow
Write-Host "Attempting to build debug APK to verify everything is working..." -ForegroundColor Cyan
try {
    flutter build apk --debug
    Write-Host "Build successful!" -ForegroundColor Green
}
catch {
    Write-Host "Build failed. Additional troubleshooting may be required." -ForegroundColor Red
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Build fix script completed!" -ForegroundColor Green
Write-Host "If you still encounter issues, please:" -ForegroundColor Yellow
Write-Host "1. Restart your computer" -ForegroundColor White
Write-Host "2. Close Android Studio completely" -ForegroundColor White
Write-Host "3. Run this script again as Administrator" -ForegroundColor White
Write-Host "========================================" -ForegroundColor Cyan

Read-Host "Press Enter to continue..."