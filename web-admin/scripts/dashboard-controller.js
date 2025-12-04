// 🎮 QRide Dashboard Controller - Main Application Controller
class DashboardController {
    constructor() {
        this.isInitialized = false;
        this.components = {};
        this.loadingScreen = null;
        this.mainDashboard = null;
        this.initStartTime = Date.now();
        
        console.log('🎮 DashboardController initialized');
    }

    /**
     * Initialize the entire dashboard
     */
    async init() {
        try {
            console.log('🚀 Starting Dashboard initialization...');
            this.showLoading();
            
            // Initialize Firebase first and wait for success
            console.log('🔥 Initializing Firebase...');
            const firebaseSuccess = await window.FirebaseConfig.init();
            
            if (!firebaseSuccess) {
                console.warn('⚠️ Firebase initialization failed, continuing with limited functionality');
            }
            
            // Initialize core components
            await this.initializeComponents();
            
            // Setup event listeners
            this.setupGlobalEventListeners();
            
            // Load initial data
            await this.loadInitialData();
            
            // Show dashboard
            await this.showDashboard();
            
            // Start background processes
            this.startBackgroundProcesses();
            
            this.isInitialized = true;
            const initTime = Date.now() - this.initStartTime;
            console.log(`✅ Dashboard initialized successfully in ${initTime}ms`);
            
        } catch (error) {
            console.error('❌ Dashboard initialization failed:', error);
            this.showError(error);
        }
    }

    /**
     * Show loading screen
     */
    showLoading() {
        this.loadingScreen = document.getElementById('loadingScreen');
        this.mainDashboard = document.getElementById('mainDashboard');
        
        if (this.loadingScreen) {
            this.loadingScreen.style.display = 'flex';
        }
        
        if (this.mainDashboard) {
            this.mainDashboard.style.display = 'none';
        }
    }

    /**
     * Initialize all components
     */
    async initializeComponents() {
        console.log('🔧 Initializing components...');
        
        const initPromises = [];

        // (Firebase is already initialized in init)
        
        // Initialize AnalyticsEngine
        if (window.AnalyticsEngine) {
            initPromises.push(
                window.AnalyticsEngine.init().then(success => {
                    this.components.analytics = window.AnalyticsEngine;
                    console.log(`📊 AnalyticsEngine: ${success ? 'SUCCESS' : 'FAILED'}`);
                }).catch(error => {
                    console.error('❌ AnalyticsEngine failed:', error);
                })
            );
        }
        
        // Initialize RealTimeFeed
        if (window.RealTimeFeed) {
            initPromises.push(
                window.RealTimeFeed.init().then(success => {
                    this.components.realTimeFeed = window.RealTimeFeed;
                    console.log(`🔴 RealTimeFeed: ${success ? 'SUCCESS' : 'FAILED'}`);
                }).catch(error => {
                    console.error('❌ RealTimeFeed failed:', error);
                })
            );
        }
        
        // Initialize UserManagement
        if (window.UserManagement) {
            initPromises.push(
                window.UserManagement.init().then(success => {
                    this.components.userManagement = window.UserManagement;
                    console.log(`👥 UserManagement: ${success ? 'SUCCESS' : 'FAILED'}`);
                }).catch(error => {
                    console.error('❌ UserManagement failed:', error);
                })
            );
        }

        // Initialize DriverManagement
        if (window.DriverManagement) {
            initPromises.push(
                window.DriverManagement.init().then(success => {
                    this.components.driverManagement = window.DriverManagement;
                    console.log(`🚗 DriverManagement: ${success ? 'SUCCESS' : 'FAILED'}`);
                }).catch(error => {
                    console.error('❌ DriverManagement failed:', error);
                })
            );
        }
        
        // Wait for all components to initialize
        await Promise.allSettled(initPromises);
        
        console.log('✅ Component initialization completed');
    }

    /**
     * Setup global event listeners
     */
    setupGlobalEventListeners() {
        console.log('📱 Setting up global event listeners...');
        
        // Chart period change
        const growthPeriodSelect = document.getElementById('growthPeriod');
        if (growthPeriodSelect && this.components.analytics) {
            growthPeriodSelect.addEventListener('change', (e) => {
                this.components.analytics.updateChartPeriod('userGrowth', e.target.value);
            });
        }
        
        // Chart export buttons
        const exportGrowthBtn = document.getElementById('exportGrowth');
        if (exportGrowthBtn && this.components.analytics) {
            exportGrowthBtn.addEventListener('click', () => {
                this.components.analytics.exportChart('userGrowth');
            });
        }
        
        const refreshMessagesBtn = document.getElementById('refreshMessages');
        if (refreshMessagesBtn && this.components.analytics) {
            refreshMessagesBtn.addEventListener('click', () => {
                this.components.analytics.refreshChart('message');
            });
        }
        
        // Notifications
        const notificationsBtn = document.getElementById('notificationsBtn');
        if (notificationsBtn) {
            notificationsBtn.addEventListener('click', () => {
                this.toggleNotificationPanel();
            });
        }
        
        const closeNotifications = document.getElementById('closeNotifications');
        if (closeNotifications) {
            closeNotifications.addEventListener('click', () => {
                this.hideNotificationPanel();
            });
        }
        
        // User management controls
        const userSearch = document.getElementById('userSearch');
        if (userSearch) {
            userSearch.addEventListener('input', (e) => {
                this.handleUserSearch(e.target.value);
            });
        }
        
        const userFilter = document.getElementById('userFilter');
        if (userFilter) {
            userFilter.addEventListener('change', (e) => {
                this.handleUserFilter(e.target.value);
            });
        }
        
        const exportUsers = document.getElementById('exportUsers');
        if (exportUsers) {
            exportUsers.addEventListener('click', () => {
                this.exportUsers();
            });
        }

        // Driver management controls
        const driverSearch = document.getElementById('driverSearch');
        if (driverSearch) {
            driverSearch.addEventListener('input', (e) => {
                this.handleDriverSearch(e.target.value);
            });
        }

        const driverFilter = document.getElementById('driverFilter');
        if (driverFilter) {
            driverFilter.addEventListener('change', (e) => {
                this.handleDriverFilter(e.target.value);
            });
        }

        const exportDrivers = document.getElementById('exportDrivers');
        if (exportDrivers) {
            exportDrivers.addEventListener('click', () => {
                this.exportDrivers();
            });
        }
        
        // Auto-refresh toggle
        const autoRefresh = document.getElementById('autoRefresh');
        if (autoRefresh) {
            autoRefresh.addEventListener('change', (e) => {
                this.toggleAutoRefresh(e.target.checked);
            });
        }
        
        // Global keyboard shortcuts
        document.addEventListener('keydown', (e) => {
            this.handleKeyboardShortcuts(e);
        });
        
        // Window events
        window.addEventListener('beforeunload', () => {
            this.cleanup();
        });
        
        window.addEventListener('resize', () => {
            this.handleResize();
        });
        
        console.log('✅ Global event listeners setup complete');
    }

    /**
     * Load initial data from Firebase
     */
    async loadInitialData() {
        try {
            console.log('📊 Loading initial data from Firebase...');
            
            if (window.FirebaseConfig && window.FirebaseConfig.isInitialized) {
                // Load analytics data first to populate the dashboard
                const analytics = await window.FirebaseConfig.getAnalytics();
                
                // Update metric cards with real data
                this.updateMetricCards(analytics);
                
                console.log('✅ Initial data loaded successfully');
            } else {
                console.warn('⚠️ Firebase not available, using default values');
            }
        } catch (error) {
            console.error('❌ Error loading initial data:', error);
        }
    }

    /**
     * Update metric cards with real Firebase data
     */
    updateMetricCards(analytics) {
        try {
            // Update total users
            const totalUsersEl = document.getElementById('totalUsers');
            if (totalUsersEl) {
                this.animateNumber(totalUsersEl, analytics.userCount);
            }

            // Update active users
            const activeUsersEl = document.getElementById('activeUsers');
            if (activeUsersEl) {
                this.animateNumber(activeUsersEl, analytics.activeUsers);
            }

            // Update safety index
            const safetyIndexEl = document.getElementById('safetyIndex');
            if (safetyIndexEl) {
                safetyIndexEl.textContent = analytics.safetyIndex.toFixed(1) + '%';
            }

            // Update total messages
            const totalMessagesEl = document.getElementById('totalMessages');
            if (totalMessagesEl) {
                this.animateNumber(totalMessagesEl, analytics.messageCount);
            }

            // Update alert count
            const alertCountEl = document.getElementById('alertCount');
            if (alertCountEl) {
                this.animateNumber(alertCountEl, analytics.emergencyAlerts);
            }

            // Update emergency count in safety metrics
            const emergencyCountEl = document.getElementById('emergencyCount');
            if (emergencyCountEl) {
                this.animateNumber(emergencyCountEl, analytics.emergencyAlerts);
            }

            // Update user counts in user section
            const totalUsersCountEl = document.getElementById('totalUsersCount');
            if (totalUsersCountEl) {
                this.animateNumber(totalUsersCountEl, analytics.userCount);
            }

            console.log('✅ Metric cards updated with Firebase data');
        } catch (error) {
            console.error('❌ Error updating metric cards:', error);
        }
    }

    /**
     * Animate number changes smoothly
     */
    animateNumber(element, targetValue) {
        if (!element || isNaN(targetValue)) return;
        
        const currentValue = parseInt(element.textContent.replace(/,/g, '')) || 0;
        const difference = targetValue - currentValue;
        
        if (difference === 0) return;
        
        const steps = 30;
        const stepValue = difference / steps;
        let currentStep = 0;

        const animation = setInterval(() => {
            currentStep++;
            const newValue = Math.round(currentValue + (stepValue * currentStep));
            element.textContent = newValue.toLocaleString();

            if (currentStep >= steps) {
                clearInterval(animation);
                element.textContent = targetValue.toLocaleString();
            }
        }, 50);
    }

    /**
     * Show main dashboard
     */
    async showDashboard() {
        return new Promise((resolve) => {
            // Add a minimum loading time for better UX
            const minLoadingTime = 1500;
            const elapsedTime = Date.now() - this.initStartTime;
            const remainingTime = Math.max(0, minLoadingTime - elapsedTime);
            
            setTimeout(() => {
                if (this.loadingScreen) {
                    this.loadingScreen.style.opacity = '0';
                    this.loadingScreen.style.transition = 'opacity 0.5s ease-out';
                    
                    setTimeout(() => {
                        this.loadingScreen.style.display = 'none';
                    }, 500);
                }
                
                if (this.mainDashboard) {
                    this.mainDashboard.style.display = 'flex';
                    this.mainDashboard.style.opacity = '0';
                    
                    setTimeout(() => {
                        this.mainDashboard.style.transition = 'opacity 0.5s ease-in';
                        this.mainDashboard.style.opacity = '1';
                    }, 100);
                }
                
                resolve();
            }, remainingTime);
        });
    }

    /**
     * Start background processes
     */
    startBackgroundProcesses() {
        console.log('🔄 Starting background processes...');
        
        // Start periodic data updates
        setInterval(() => {
            this.updateDashboardData();
        }, 30000); // Every 30 seconds
        
        // Start connection monitoring
        this.startConnectionMonitoring();
        
        // Start performance monitoring
        this.startPerformanceMonitoring();
        
        console.log('✅ Background processes started');
    }

    /**
     * Update dashboard data
     */
    updateDashboardData() {
        if (!this.isInitialized) return;
        
        // Update analytics if available
        if (this.components.analytics) {
            this.components.analytics.updateRealTimeMetrics();
        }
        
        console.log('📊 Dashboard data updated');
    }

    /**
     * Start connection monitoring
     */
    startConnectionMonitoring() {
        const updateConnectionStatus = () => {
            const isOnline = navigator.onLine;
            const statusElements = document.querySelectorAll('.connection-status');
            
            statusElements.forEach(element => {
                element.textContent = isOnline ? 'Online' : 'Offline';
                element.className = `connection-status ${isOnline ? 'online' : 'offline'}`;
            });
        };
        
        window.addEventListener('online', updateConnectionStatus);
        window.addEventListener('offline', updateConnectionStatus);
        
        // Initial status
        updateConnectionStatus();
    }

    /**
     * Start performance monitoring
     */
    startPerformanceMonitoring() {
        // Monitor page load performance
        if ('performance' in window) {
            const navigation = performance.getEntriesByType('navigation')[0];
            if (navigation) {
                console.log(`📈 Page Load Performance:
                    - DNS: ${navigation.domainLookupEnd - navigation.domainLookupStart}ms
                    - Connect: ${navigation.connectEnd - navigation.connectStart}ms
                    - Response: ${navigation.responseEnd - navigation.responseStart}ms
                    - DOM: ${navigation.domContentLoadedEventEnd - navigation.domContentLoadedEventStart}ms
                    - Total: ${navigation.loadEventEnd - navigation.navigationStart}ms`);
            }
        }
        
        // Monitor memory usage (if available)
        if ('memory' in performance) {
            setInterval(() => {
                const memory = performance.memory;
                if (memory.usedJSHeapSize > memory.jsHeapSizeLimit * 0.9) {
                    console.warn('⚠️ High memory usage detected');
                }
            }, 60000);
        }
    }

    /**
     * Handle keyboard shortcuts
     */
    handleKeyboardShortcuts(e) {
        // Ctrl/Cmd + R: Refresh dashboard
        if ((e.ctrlKey || e.metaKey) && e.key === 'r') {
            e.preventDefault();
            this.refreshDashboard();
        }
        
        // Ctrl/Cmd + E: Export data
        if ((e.ctrlKey || e.metaKey) && e.key === 'e') {
            e.preventDefault();
            this.exportAllData();
        }
        
        // Ctrl/Cmd + N: Show notifications
        if ((e.ctrlKey || e.metaKey) && e.key === 'n') {
            e.preventDefault();
            this.toggleNotificationPanel();
        }
        
        // Escape: Close panels
        if (e.key === 'Escape') {
            this.hideNotificationPanel();
        }
    }

    /**
     * Handle window resize
     */
    handleResize() {
        // Debounce resize events
        clearTimeout(this.resizeTimeout);
        this.resizeTimeout = setTimeout(() => {
            // Update charts
            if (this.components.analytics && this.components.analytics.charts) {
                Object.values(this.components.analytics.charts).forEach(chart => {
                    if (chart && typeof chart.resize === 'function') {
                        chart.resize();
                    }
                });
            }
        }, 250);
    }

    /**
     * Toggle notification panel
     */
    toggleNotificationPanel() {
        const panel = document.getElementById('notificationPanel');
        if (!panel) return;
        
        const isVisible = panel.style.display === 'block';
        
        if (isVisible) {
            this.hideNotificationPanel();
        } else {
            this.showNotificationPanel();
        }
    }

    /**
     * Show notification panel
     */
    showNotificationPanel() {
        const panel = document.getElementById('notificationPanel');
        if (!panel) return;
        
        panel.style.display = 'block';
        panel.style.opacity = '0';
        panel.style.transform = 'translateX(100%)';
        
        setTimeout(() => {
            panel.style.transition = 'all 0.3s ease-out';
            panel.style.opacity = '1';
            panel.style.transform = 'translateX(0)';
        }, 10);
        
        // Load notifications
        this.loadNotifications();
    }

    /**
     * Hide notification panel
     */
    hideNotificationPanel() {
        const panel = document.getElementById('notificationPanel');
        if (!panel) return;
        
        panel.style.transition = 'all 0.3s ease-in';
        panel.style.opacity = '0';
        panel.style.transform = 'translateX(100%)';
        
        setTimeout(() => {
            panel.style.display = 'none';
        }, 300);
    }

    /**
     * Load notifications
     */
    loadNotifications() {
        const notificationList = document.getElementById('notificationList');
        if (!notificationList) return;
        
        // Sample notifications
        const notifications = [
            {
                id: 1,
                type: 'emergency',
                title: 'Emergency Alert',
                message: 'New emergency alert from Juan Santos in Quezon City',
                time: '2 minutes ago',
                unread: true
            },
            {
                id: 2,
                type: 'system',
                title: 'System Update',
                message: 'Database backup completed successfully',
                time: '15 minutes ago',
                unread: true
            },
            {
                id: 3,
                type: 'user',
                title: 'New User Registration',
                message: '5 new users registered in the last hour',
                time: '1 hour ago',
                unread: false
            }
        ];
        
        notificationList.innerHTML = notifications.map(notification => `
            <div class="notification-item ${notification.unread ? 'unread' : ''}" data-id="${notification.id}">
                <div class="notification-icon ${notification.type}">
                    <i class="fas fa-${this.getNotificationIcon(notification.type)}"></i>
                </div>
                <div class="notification-content">
                    <div class="notification-title">${notification.title}</div>
                    <div class="notification-message">${notification.message}</div>
                    <div class="notification-time">${notification.time}</div>
                </div>
                ${notification.unread ? '<div class="notification-dot"></div>' : ''}
            </div>
        `).join('');
    }

    /**
     * Get notification icon
     */
    getNotificationIcon(type) {
        const icons = {
            emergency: 'exclamation-triangle',
            system: 'cog',
            user: 'user',
            message: 'envelope'
        };
        return icons[type] || 'bell';
    }

    /**
     * Handle user search
     */
    handleUserSearch(query) {
        console.log(`🔍 Searching users: ${query}`);
        // Delegate to UserManagement component
        if (this.components.userManagement) {
            this.components.userManagement.currentSearch = query;
            this.components.userManagement.currentPage = 1;
            this.components.userManagement.filterUsers();
            this.components.userManagement.renderUserTable();
            this.components.userManagement.renderPagination();
        }
    }

    /**
     * Handle user filter
     */
    handleUserFilter(filter) {
        console.log(`🔽 Filtering users: ${filter}`);
        // Delegate to UserManagement component
        if (this.components.userManagement) {
            this.components.userManagement.currentFilter = filter;
            this.components.userManagement.currentPage = 1;
            this.components.userManagement.filterUsers();
            this.components.userManagement.renderUserTable();
            this.components.userManagement.renderPagination();
        }
    }

    /**
     * Export users
     */
    exportUsers() {
        console.log('📥 Exporting users...');
        // Delegate to UserManagement component
        if (this.components.userManagement) {
            this.components.userManagement.exportUsers();
        } else {
            this.showToast('User Management not available', 'warning');
        }
    }

    /**
     * Toggle auto-refresh
     */
    toggleAutoRefresh(enabled) {
        console.log(`🔄 Auto-refresh: ${enabled ? 'ENABLED' : 'DISABLED'}`);
        
        if (enabled) {
            this.startAutoRefresh();
        } else {
            this.stopAutoRefresh();
        }
    }

    /**
     * Handle driver search
     */
    handleDriverSearch(query) {
        console.log(`🔍 Searching drivers: ${query}`);
        // Delegate to DriverManagement component
        if (this.components.driverManagement) {
            this.components.driverManagement.currentSearch = query;
            this.components.driverManagement.currentPage = 1;
            this.components.driverManagement.filterDrivers();
            this.components.driverManagement.renderDriverTable();
            this.components.driverManagement.renderPagination();
        }
    }

    /**
     * Handle driver filter
     */
    handleDriverFilter(filter) {
        console.log(`🔽 Filtering drivers: ${filter}`);
        // Delegate to DriverManagement component
        if (this.components.driverManagement) {
            this.components.driverManagement.currentFilter = filter;
            this.components.driverManagement.currentPage = 1;
            this.components.driverManagement.filterDrivers();
            this.components.driverManagement.renderDriverTable();
            this.components.driverManagement.renderPagination();
        }
    }

    /**
     * Export drivers
     */
    exportDrivers() {
        console.log('📥 Exporting drivers...');
        // Delegate to DriverManagement component
        if (this.components.driverManagement) {
            this.components.driverManagement.exportDrivers();
        } else {
            this.showToast('Driver Management not available', 'warning');
        }
    }

    /**
     * Start auto-refresh
     */
    startAutoRefresh() {
        if (this.autoRefreshInterval) {
            clearInterval(this.autoRefreshInterval);
        }
        
        this.autoRefreshInterval = setInterval(() => {
            this.updateDashboardData();
        }, 30000);
    }

    /**
     * Stop auto-refresh
     */
    stopAutoRefresh() {
        if (this.autoRefreshInterval) {
            clearInterval(this.autoRefreshInterval);
            this.autoRefreshInterval = null;
        }
    }

    /**
     * Refresh entire dashboard
     */
    refreshDashboard() {
        console.log('🔄 Refreshing entire dashboard...');
        
        // Refresh all components
        Object.values(this.components).forEach(component => {
            if (component && typeof component.refresh === 'function') {
                component.refresh();
            }
        });
        
        // Update data
        this.updateDashboardData();
        
        this.showToast('Dashboard refreshed!', 'success');
    }

    /**
     * Export all data
     */
    exportAllData() {
        console.log('📥 Exporting all dashboard data...');
        
        // Export from all components
        if (this.components.analytics) {
            this.components.analytics.exportChart('userGrowth');
            this.components.analytics.exportChart('messageChart');
            this.components.analytics.exportChart('scanAnalyticsChart');
        }
        
        if (this.components.realTimeFeed) {
            this.components.realTimeFeed.exportActivities();
        }
        
        if (this.components.userManagement) {
            this.components.userManagement.exportUsers();
        }
        
        if (this.components.driverManagement) {
            this.components.driverManagement.exportDrivers();
        }
        
        // Export Firebase data if available
        if (window.FirebaseConfig && window.FirebaseConfig.isInitialized) {
            window.FirebaseConfig.exportData('messages', 'qride-messages');
            window.FirebaseConfig.exportData('activities', 'qride-activities');
        }
        
        this.showToast('Complete data export initiated!', 'success');
    }

    /**
     * Show toast notification
     */
    showToast(message, type = 'info') {
        const toast = document.createElement('div');
        toast.className = `toast toast-${type}`;
        toast.innerHTML = `
            <div class="toast-icon">
                <i class="fas fa-${this.getToastIcon(type)}"></i>
            </div>
            <div class="toast-message">${message}</div>
        `;
        
        document.body.appendChild(toast);
        
        // Animate in
        setTimeout(() => {
            toast.style.opacity = '1';
            toast.style.transform = 'translateY(0)';
        }, 10);
        
        // Auto remove
        setTimeout(() => {
            toast.style.opacity = '0';
            toast.style.transform = 'translateY(-100%)';
            setTimeout(() => {
                document.body.removeChild(toast);
            }, 300);
        }, 3000);
    }

    /**
     * Get toast icon
     */
    getToastIcon(type) {
        const icons = {
            success: 'check-circle',
            error: 'times-circle',
            warning: 'exclamation-triangle',
            info: 'info-circle'
        };
        return icons[type] || 'info-circle';
    }

    /**
     * Show error state
     */
    showError(error) {
        const errorHtml = `
            <div class="error-screen">
                <div class="error-content">
                    <div class="error-icon">
                        <i class="fas fa-exclamation-triangle"></i>
                    </div>
                    <h2>Dashboard Error</h2>
                    <p>Unable to initialize the dashboard. Please check the console for details.</p>
                    <button onclick="location.reload()" class="error-retry-btn">
                        <i class="fas fa-redo"></i> Retry
                    </button>
                </div>
            </div>
        `;
        
        document.body.innerHTML = errorHtml;
        console.error('Dashboard Error:', error);
    }

    /**
     * Cleanup resources
     */
    cleanup() {
        console.log('🧹 Cleaning up dashboard resources...');
        
        // Stop intervals
        if (this.autoRefreshInterval) {
            clearInterval(this.autoRefreshInterval);
        }
        
        if (this.resizeTimeout) {
            clearTimeout(this.resizeTimeout);
        }
        
        // Cleanup components
        Object.values(this.components).forEach(component => {
            if (component && typeof component.destroy === 'function') {
                component.destroy();
            }
        });
        
        this.isInitialized = false;
        console.log('✅ Dashboard cleanup completed');
    }

    /**
     * Get dashboard status
     */
    getStatus() {
        return {
            initialized: this.isInitialized,
            components: Object.keys(this.components),
            uptime: Date.now() - this.initStartTime
        };
    }
}

// Create global instance
window.DashboardController = new DashboardController();

// Auto-initialize when DOM is ready
if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', () => {
        window.DashboardController.init();
    });
} else {
    window.DashboardController.init();
}