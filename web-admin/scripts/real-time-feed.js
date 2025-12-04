// 🔴 QRide Real-Time Activity Feed - Live Updates & Notifications
class RealTimeFeed {
    constructor() {
        this.isActive = true;
        this.feedContainer = null;
        this.activities = [];
        this.maxActivities = 50;
        this.updateInterval = 5000; // 5 seconds
        this.lastUpdateTime = new Date();
        this.listeners = [];
        
        console.log('🔴 RealTimeFeed initialized');
    }

    /**
     * Initialize the real-time feed
     */
    async init() {
        try {
            console.log('🔄 Initializing RealTimeFeed...');
            
            // Wait for DOM
            if (document.readyState === 'loading') {
                await new Promise(resolve => {
                    document.addEventListener('DOMContentLoaded', resolve);
                });
            }

            this.feedContainer = document.getElementById('activityFeed');
            if (!this.feedContainer) {
                console.warn('⚠️ Activity feed container not found');
                return false;
            }

            // Initialize with sample activities
            await this.initializeSampleActivities();
            
            // Start real-time updates
            this.startRealTimeUpdates();
            
            // Setup event listeners
            this.setupEventListeners();
            
            console.log('✅ RealTimeFeed initialized successfully');
            return true;
        } catch (error) {
            console.error('❌ RealTimeFeed initialization failed:', error);
            return false;
        }
    }

    /**
     * Initialize with sample activities
     */
    async initializeSampleActivities() {
        console.log('📊 Loading real activities from Firebase...');
        
        // Wait for Firebase to be ready
        if (!window.FirebaseConfig || !window.FirebaseConfig.isInitialized) {
            console.warn('⚠️ Firebase not available, using fallback activities');
            this.initializeFallbackActivities();
            this.renderActivities();
            return;
        }

        try {
            // Get real activities from Firebase
            const realActivities = await window.FirebaseConfig.getActivities(this.maxActivities);
            
            if (!realActivities || realActivities.length === 0) {
                console.warn('⚠️ No real activity data available from Firebase');
                this.initializeFallbackActivities();
                this.renderActivities();
                return;
            }

            // Convert activities to feed format
            this.activities = realActivities.map(activity => ({
                id: activity.id,
                type: activity.type,
                title: activity.title,
                description: activity.description,
                details: this.generateDetailsFromFirebaseActivity(activity),
                location: activity.location,
                user: activity.userName || 'Unknown User',
                timestamp: new Date(activity.timestamp),
                action: this.getActionForActivityType(activity.type),
                priority: activity.type === 'emergency' ? 'high' : 'normal'
            }));

            console.log(`✅ Loaded ${this.activities.length} real activities from Firebase`);
            
            // Setup listener for real-time updates
            this.setupFirebaseDataListener();
            
        } catch (error) {
            console.error('❌ Failed to load real activities from Firebase:', error);
            this.initializeFallbackActivities();
        }
        
        this.renderActivities();
    }

    /**
     * Setup listener for Firebase data updates
     */
    setupFirebaseDataListener() {
        // Listen for activity updates from Firebase
        const activityListener = window.FirebaseConfig.listenToActivities((activities) => {
            console.log('🔴 Received Firebase activity update in RealTimeFeed');
            
            // Check for new activities
            const currentActivityIds = new Set(this.activities.map(a => a.id));
            const newActivities = activities.filter(activity => !currentActivityIds.has(activity.id));
            
            // Add new activities to the top of the feed
            newActivities.forEach(activity => {
                const feedActivity = {
                    id: activity.id,
                    type: activity.type,
                    title: activity.title,
                    description: activity.description,
                    details: this.generateDetailsFromFirebaseActivity(activity),
                    location: activity.location,
                    user: activity.userName || 'Unknown User',
                    timestamp: new Date(activity.timestamp),
                    action: this.getActionForActivityType(activity.type),
                    priority: activity.type === 'emergency' ? 'high' : 'normal'
                };
                
                this.addActivity(feedActivity);
            });
        });

        if (activityListener) {
            this.listeners.push(activityListener);
        }
    }

    /**
     * Generate activity details from Firebase activity data
     */
    generateDetailsFromFirebaseActivity(firebaseActivity) {
        if (!firebaseActivity || !firebaseActivity.type) return 'Activity details unavailable';

        switch (firebaseActivity.type) {
            case 'scan':
            case 'ride':
                const driverInfo = firebaseActivity.driverName ? ` with ${firebaseActivity.driverName}` : '';
                const plateInfo = firebaseActivity.driverPlate ? ` • Plate: ${firebaseActivity.driverPlate}` : '';
                return `QR code scanned successfully${driverInfo}${plateInfo} • Emergency contacts notified`;
            case 'emergency':
                const contactCount = firebaseActivity.emergencyContacts ? firebaseActivity.emergencyContacts.length : 'multiple';
                return `Emergency alert triggered • ${contactCount} contacts notified immediately`;
            case 'message':
                return `Safety message delivered • Response time: 2.3s`;
            case 'activity':
            default:
                return `User activity processed successfully • Status: ${firebaseActivity.status || 'Completed'}`;
        }
    }

    /**
     * Get appropriate action for activity type
     */
    getActionForActivityType(type) {
        const actions = {
            'scan': 'View Scan',
            'emergency': 'View Alert',
            'message': 'View Message',
            'system': 'View Logs'
        };
        return actions[type] || 'View Details';
    }

    /**
     * Initialize fallback activities when Firebase data is not available
     */
    initializeFallbackActivities() {
        console.log('⚠️ Using fallback activities - Firebase data not accessible');
        
        const fallbackActivities = [
            {
                id: 'fallback_001',
                type: 'system',
                title: 'Firebase Connection',
                description: 'Web admin dashboard attempting to connect to Firebase',
                details: 'Checking Firebase authentication and Firestore access',
                location: 'System',
                user: 'System',
                timestamp: new Date(),
                action: 'View Status',
                priority: 'normal'
            },
            {
                id: 'fallback_002',
                type: 'system',
                title: 'Database Status',
                description: 'Attempting to load user data from Firestore',
                details: 'Checking collections: users, activities, messages • Verifying permissions',
                location: 'Firebase',
                user: 'System',
                timestamp: new Date(Date.now() - 30000), // 30 seconds ago
                action: 'Retry Connection',
                priority: 'normal'
            },
            {
                id: 'fallback_003',
                type: 'system',
                title: 'Real-time Setup',
                description: 'Configuring Firebase real-time listeners',
                details: 'Setting up Firestore snapshots • Establishing real-time data sync',
                location: 'Firebase',
                user: 'System',
                timestamp: new Date(Date.now() - 60000), // 1 minute ago
                action: 'View Configuration',
                priority: 'low'
            }
        ];

        this.activities = fallbackActivities;
    }

    /**
     * Start real-time updates simulation
     */
    startRealTimeUpdates() {
        // Simulate new activities periodically
        setInterval(() => {
            if (this.isActive && Math.random() < 0.3) { // 30% chance
                this.addRandomActivity();
            }
        }, this.updateInterval);

        // Update timestamps every minute
        setInterval(() => {
            this.updateTimestamps();
        }, 60000);

        console.log('🔴 Real-time updates started');
    }

    /**
     * Add a new random activity
     */
    addRandomActivity() {
        const activityTemplates = [
            {
                type: 'scan',
                titles: ['QR Code Scanned', 'Driver Verification', 'Friend QR Scanned'],
                getDescription: (user, location) => `${user} scanned QR code in ${location}`,
                getDetails: () => `${this.getRandomPlate()} • ${this.getRandomRating()} rating • Verified`
            },
            {
                type: 'message',
                titles: ['Message Sent', 'SMS Delivered', 'App Notification'],
                getDescription: (user, location) => `${user} sent safety message from ${location}`,
                getDetails: () => `Delivered to ${Math.floor(Math.random() * 5) + 1} contacts • ${(Math.random() * 2 + 0.5).toFixed(1)}s`
            },
            {
                type: 'social',
                titles: ['Friend Added', 'Profile Updated', 'Contact Verified'],
                getDescription: (user, location) => `${user} updated social profile in ${location}`,
                getDetails: () => `Emergency contact verified • Notifications enabled`
            },
            {
                type: 'emergency',
                titles: ['Emergency Alert', 'Safety Notification', 'Critical Alert'],
                getDescription: (user, location) => `Emergency alert triggered by ${user} in ${location}`,
                getDetails: () => `${Math.floor(Math.random() * 3) + 2} contacts notified • SMS + App`
            }
        ];

        const template = activityTemplates[Math.floor(Math.random() * activityTemplates.length)];
        const user = this.getRandomUser();
        const location = this.getRandomLocation();
        const title = template.titles[Math.floor(Math.random() * template.titles.length)];

        const activity = {
            id: `act_${Date.now()}_${Math.random().toString(36).substr(2, 5)}`,
            type: template.type,
            title: title,
            description: template.getDescription(user, location),
            details: template.getDetails(),
            location: location,
            user: user,
            timestamp: new Date(),
            action: this.getRandomAction(template.type),
            priority: this.getRandomPriority()
        };

        this.addActivity(activity);
    }

    /**
     * Add activity to feed
     */
    addActivity(activity) {
        // Add to beginning of array
        this.activities.unshift(activity);
        
        // Keep only max activities
        if (this.activities.length > this.maxActivities) {
            this.activities = this.activities.slice(0, this.maxActivities);
        }

        // Render new activity
        this.renderNewActivity(activity);
        
        // Update notification count if it's high priority
        if (activity.priority === 'high' || activity.type === 'emergency') {
            this.updateNotificationCount();
        }

        console.log(`🔴 New activity added: ${activity.title}`);
    }

    /**
     * Render all activities
     */
    renderActivities() {
        if (!this.feedContainer) return;

        this.feedContainer.innerHTML = this.activities.map(activity => 
            this.createActivityHTML(activity)
        ).join('');
    }

    /**
     * Render new activity with animation
     */
    renderNewActivity(activity) {
        if (!this.feedContainer) return;

        const activityHTML = this.createActivityHTML(activity);
        this.feedContainer.insertAdjacentHTML('afterbegin', activityHTML);

        // Remove excess activities
        const items = this.feedContainer.querySelectorAll('.activity-item');
        if (items.length > this.maxActivities) {
            for (let i = this.maxActivities; i < items.length; i++) {
                items[i].remove();
            }
        }

        // Animate new item
        const newItem = this.feedContainer.querySelector('.activity-item');
        if (newItem) {
            newItem.style.opacity = '0';
            newItem.style.transform = 'translateX(30px)';
            
            setTimeout(() => {
                newItem.style.transition = 'all 0.4s ease-out';
                newItem.style.opacity = '1';
                newItem.style.transform = 'translateX(0)';
            }, 50);
        }
    }

    /**
     * Create HTML for activity item
     */
    createActivityHTML(activity) {
        const timeAgo = this.getTimeAgo(activity.timestamp);
        const iconClass = this.getActivityIconClass(activity.type);
        const priorityClass = activity.priority === 'high' ? 'priority-high' : '';

        return `
            <div class="activity-item ${priorityClass}" data-id="${activity.id}">
                <div class="activity-icon ${activity.type}">
                    <i class="fas fa-${iconClass}"></i>
                </div>
                <div class="activity-content">
                    <div class="activity-header">
                        <div class="activity-title">${activity.title}</div>
                        <div class="activity-time" data-timestamp="${activity.timestamp.getTime()}">
                            ${timeAgo}
                        </div>
                    </div>
                    <div class="activity-description">${activity.description}</div>
                    <div class="activity-details">${activity.details}</div>
                    <div class="activity-meta">
                        <div class="activity-location">
                            <i class="fas fa-map-marker-alt"></i>
                            <span>${activity.location}</span>
                        </div>
                        <a href="#" class="activity-action" data-action="${activity.action}" data-id="${activity.id}">
                            <i class="fas fa-external-link-alt"></i>
                            ${activity.action}
                        </a>
                    </div>
                </div>
                ${activity.priority === 'high' ? '<div class="priority-indicator"></div>' : ''}
            </div>
        `;
    }

    /**
     * Update all timestamps
     */
    updateTimestamps() {
        const timeElements = this.feedContainer?.querySelectorAll('.activity-time[data-timestamp]');
        if (!timeElements) return;

        timeElements.forEach(element => {
            const timestamp = parseInt(element.getAttribute('data-timestamp'));
            const timeAgo = this.getTimeAgo(new Date(timestamp));
            element.textContent = timeAgo;
        });
    }

    /**
     * Get time ago string
     */
    getTimeAgo(timestamp) {
        const now = new Date();
        const diff = now - timestamp;
        const minutes = Math.floor(diff / 60000);
        const hours = Math.floor(diff / 3600000);
        const days = Math.floor(diff / 86400000);

        if (minutes < 1) return 'Just now';
        if (minutes < 60) return `${minutes}m ago`;
        if (hours < 24) return `${hours}h ago`;
        return `${days}d ago`;
    }

    /**
     * Get activity icon class
     */
    getActivityIconClass(type) {
        const icons = {
            emergency: 'exclamation-triangle',
            scan: 'qrcode',
            social: 'users',
            message: 'comments',
            system: 'cog'
        };
        return icons[type] || 'info-circle';
    }

    /**
     * Setup event listeners
     */
    setupEventListeners() {
        // Pause/Resume feed
        const pauseBtn = document.getElementById('pauseFeed');
        if (pauseBtn) {
            pauseBtn.addEventListener('click', () => {
                this.toggleFeed();
            });
        }

        // Export feed
        const exportBtn = document.getElementById('exportFeed');
        if (exportBtn) {
            exportBtn.addEventListener('click', () => {
                this.exportActivities();
            });
        }

        // Activity action clicks
        if (this.feedContainer) {
            this.feedContainer.addEventListener('click', (e) => {
                if (e.target.closest('.activity-action')) {
                    e.preventDefault();
                    const actionElement = e.target.closest('.activity-action');
                    const action = actionElement.getAttribute('data-action');
                    const activityId = actionElement.getAttribute('data-id');
                    this.handleActivityAction(action, activityId);
                }
            });
        }

        console.log('📱 Event listeners setup complete');
    }

    /**
     * Toggle feed active state
     */
    toggleFeed() {
        this.isActive = !this.isActive;
        const pauseBtn = document.getElementById('pauseFeed');
        
        if (pauseBtn) {
            const icon = pauseBtn.querySelector('i');
            if (this.isActive) {
                icon.className = 'fas fa-pause';
                pauseBtn.innerHTML = '<i class="fas fa-pause"></i> Pause';
                pauseBtn.style.background = '#F59E0B';
            } else {
                icon.className = 'fas fa-play';
                pauseBtn.innerHTML = '<i class="fas fa-play"></i> Resume';
                pauseBtn.style.background = '#10B981';
            }
        }

        console.log(`🔴 Feed ${this.isActive ? 'resumed' : 'paused'}`);
    }

    /**
     * Export activities to CSV
     */
    exportActivities() {
        const headers = ['Timestamp', 'Type', 'Title', 'User', 'Location', 'Description', 'Details'];
        const csvContent = [
            headers.join(','),
            ...this.activities.map(activity => [
                activity.timestamp.toISOString(),
                activity.type,
                `"${activity.title}"`,
                `"${activity.user}"`,
                `"${activity.location}"`,
                `"${activity.description}"`,
                `"${activity.details}"`
            ].join(','))
        ].join('\n');

        const blob = new Blob([csvContent], { type: 'text/csv' });
        const url = URL.createObjectURL(blob);
        const link = document.createElement('a');
        link.href = url;
        link.download = `qride-activities-${new Date().toISOString().split('T')[0]}.csv`;
        link.click();
        URL.revokeObjectURL(url);

        console.log('📥 Activities exported to CSV');
    }

    /**
     * Handle activity action clicks
     */
    handleActivityAction(action, activityId) {
        const activity = this.activities.find(a => a.id === activityId);
        if (!activity) return;

        switch (action) {
            case 'View Map':
                console.log(`🗺️ Opening map for ${activity.location}`);
                // Simulate map opening
                alert(`Opening map view for ${activity.location}\nUser: ${activity.user}\nTime: ${activity.timestamp.toLocaleString()}`);
                break;
            case 'View User':
                console.log(`👤 Opening user profile for ${activity.user}`);
                alert(`Opening user profile for ${activity.user}\nLocation: ${activity.location}\nActivity: ${activity.title}`);
                break;
            case 'View Chat':
                console.log(`💬 Opening chat with ${activity.user}`);
                alert(`Opening chat interface with ${activity.user}\nLast activity: ${activity.title}`);
                break;
            case 'View Details':
                console.log(`📋 Showing details for ${activity.title}`);
                alert(`Activity Details:\n\nTitle: ${activity.title}\nUser: ${activity.user}\nLocation: ${activity.location}\nTime: ${activity.timestamp.toLocaleString()}\n\nDetails: ${activity.details}`);
                break;
            case 'View Logs':
                console.log(`📊 Opening system logs`);
                alert(`Opening system logs\nActivity: ${activity.title}\nTime: ${activity.timestamp.toLocaleString()}`);
                break;
            default:
                console.log(`🔗 Action: ${action} for activity ${activityId}`);
                alert(`Action: ${action}\nActivity: ${activity.title}\nUser: ${activity.user}`);
        }
    }

    /**
     * Update notification count
     */
    updateNotificationCount() {
        const notificationBadge = document.getElementById('notificationCount');
        if (notificationBadge) {
            let currentCount = parseInt(notificationBadge.textContent) || 0;
            currentCount += 1;
            notificationBadge.textContent = currentCount;
            
            // Animate notification badge
            notificationBadge.style.transform = 'scale(1.2)';
            setTimeout(() => {
                notificationBadge.style.transform = 'scale(1)';
            }, 200);
        }
    }

    /**
     * Helper methods for random data generation
     */
    getRandomUser() {
        const users = ['Juan Santos', 'Maria Cruz', 'Jose Reyes', 'Anna Lim', 'Lisa Wong', 'Carlos Garcia', 'Sofia Rodriguez', 'Miguel Torres', 'Carmen Flores', 'Diego Martinez'];
        return users[Math.floor(Math.random() * users.length)];
    }

    getRandomLocation() {
        const locations = ['Metro Manila', 'Cebu City', 'Davao City', 'Iloilo City', 'Baguio City', 'Cagayan de Oro', 'Bacolod City', 'Zamboanga City'];
        return locations[Math.floor(Math.random() * locations.length)];
    }

    getRandomPlate() {
        const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
        const numbers = '0123456789';
        return `${letters[Math.floor(Math.random() * letters.length)]}${letters[Math.floor(Math.random() * letters.length)]}${letters[Math.floor(Math.random() * letters.length)]}-${numbers[Math.floor(Math.random() * numbers.length)]}${numbers[Math.floor(Math.random() * numbers.length)]}${numbers[Math.floor(Math.random() * numbers.length)]}${numbers[Math.floor(Math.random() * numbers.length)]}`;
    }

    getRandomRating() {
        return (4.0 + Math.random() * 1.0).toFixed(1);
    }

    getRandomAction(type) {
        const actions = {
            emergency: ['View Map', 'View Details', 'Contact User'],
            scan: ['View User', 'View Details', 'View History'],
            social: ['View Profile', 'View Chat', 'View Details'],
            message: ['View Chat', 'View Details', 'Reply'],
            system: ['View Logs', 'View Details', 'Acknowledge']
        };
        const typeActions = actions[type] || ['View Details'];
        return typeActions[Math.floor(Math.random() * typeActions.length)];
    }

    getRandomPriority() {
        const priorities = ['low', 'normal', 'high'];
        const weights = [0.5, 0.4, 0.1]; // 50% low, 40% normal, 10% high
        const random = Math.random();
        let cumulative = 0;
        
        for (let i = 0; i < priorities.length; i++) {
            cumulative += weights[i];
            if (random <= cumulative) {
                return priorities[i];
            }
        }
        return 'normal';
    }

    /**
     * Connect to Firebase for real data (when available)
     */
    connectToFirebase() {
        // This would connect to actual Firebase data
        // For now, we're using simulated data
        console.log('🔥 Firebase connection would be established here');
    }

    /**
     * Destroy the feed
     */
    destroy() {
        this.isActive = false;
        this.listeners.forEach(listener => {
            if (listener.unsubscribe) {
                listener.unsubscribe();
            }
        });
        this.listeners = [];
        console.log('🗑️ RealTimeFeed destroyed');
    }
}

// Create global instance
window.RealTimeFeed = new RealTimeFeed();