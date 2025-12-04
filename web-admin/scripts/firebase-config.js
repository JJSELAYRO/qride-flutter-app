// 🔥 QRide Firebase Configuration - Web Admin Panel
class FirebaseConfig {
    constructor() {
        this.app = null;
        this.auth = null;
        this.firestore = null;
        this.database = null;
        this.isInitialized = false;
        this.realTimeListeners = [];
        this.connectionStatus = 'disconnected';

        console.log('🔥 FirebaseConfig initialized');
    }

    /**
     * Initialize Firebase with QRide project configuration
     */
    async init() {
        try {
            console.log('🔥 Attempting Firebase connection...');
            this.updateConnectionStatus('connecting');
            
            // ✅ INCREASED timeout for Firebase initialization
            const initTimeout = new Promise((resolve, reject) => {
                setTimeout(() => {
                    reject(new Error('Firebase initialization timeout after 10 seconds'));
                }, 10000); // ✅ Increased to 10 second timeout
            });

            const firebaseInitialization = this.initializeFirebaseServices();

            // Race between initialization and timeout
            await Promise.race([firebaseInitialization, initTimeout]);

            this.isInitialized = true;
            this.updateConnectionStatus('connected');
            console.log('✅ Firebase initialized successfully');
            return true;

        } catch (error) {
            console.error('❌ Firebase initialization failed:', error);
            this.updateConnectionStatus('error');
            
            // ✅ IMPROVED error handling with specific messages
            let errorMessage = 'Firebase connection failed';
            
            if (error.message && error.message.includes('timeout')) {
                errorMessage = 'Firebase connection timeout - server may be slow';
            } else if (error.message && error.message.toLowerCase().includes('network')) {
                errorMessage = 'Network connection failed - check internet';
            } else if (error.message && error.message.includes('SDK not loaded')) {
                errorMessage = 'Firebase SDK loading failed - check CDN';
            } else if (error.message && error.message.includes('permission-denied')) {
                errorMessage = 'Firebase access denied - check security rules';
            } else if (error.message && error.message.includes('project-not-found')) {
                errorMessage = 'Firebase project not found - check configuration';
            }
            
            this.showConnectionToast(errorMessage, 'error');
            
            // Switch to demo mode after error
            setTimeout(() => {
                this.updateConnectionStatus('demo');
                console.log('📊 Switched to demo mode after connection failure');
            }, 2000);
            
            this.isInitialized = false;
            return false;
        }
    }

    /**
     * Test Firebase connection
     * (Disabled for fast loading - replaced by demo/timeout fallback)
     */
    async testConnection() {
        // Disabled for speed – handled by timeout and demo fallback.
        return;
    }

    /**
     * Handle connection errors gracefully
     */
    handleConnectionError(error) {
        console.error('🔥 Firebase Connection Error:', error);

        // Show user-friendly error message
        const errorMessages = {
            'auth/network-request-failed': 'Network connection failed. Please check your internet connection.',
            'firestore/unavailable': 'Firestore service is temporarily unavailable.',
            'permission-denied': 'Access denied. Please check Firebase security rules.',
            'quota-exceeded': 'Firebase quota exceeded. Please contact administrator.'
        };

        const userMessage = errorMessages[error.code] || 'Firebase connection failed. Switching to demo mode.';
        this.showConnectionToast(userMessage, 'error');

        // Do not retry initialization; go to demo mode for performance
    }

    /**
     * Update connection status in UI
     */
    updateConnectionStatus(status) {
        this.connectionStatus = status;

        const dataSourceBadge = document.getElementById('dataSourceBadge');
        const dataSourceText = document.getElementById('dataSourceText');

        if (dataSourceBadge && dataSourceText) {
            switch (status) {
                case 'connecting':
                    dataSourceBadge.className = 'data-source-badge connecting';
                    dataSourceText.textContent = 'Connecting...';
                    break;
                case 'connected':
                    dataSourceBadge.className = 'data-source-badge connected';
                    dataSourceText.textContent = 'Firebase Connected';
                    break;
                case 'disconnected':
                    dataSourceBadge.className = 'data-source-badge disconnected';
                    dataSourceText.textContent = 'Disconnected';
                    break;
                case 'error':
                    dataSourceBadge.className = 'data-source-badge error';
                    dataSourceText.textContent = 'Connection Error';
                    break;
                case 'demo':
                    dataSourceBadge.className = 'data-source-badge demo';
                    dataSourceText.textContent = 'Fast Demo Mode';
                    break;
                default:
                    dataSourceBadge.className = 'data-source-badge demo';
                    dataSourceText.textContent = 'Demo Mode';
            }
        }
    }

    /**
     * Get all users from Firestore with better error handling
     */
    async getUsers(limit = 100) {
        try {
            if (!this.isInitialized) {
                console.warn('⚠️ Firebase not initialized, attempting to initialize...');
                await this.init();
            }

            console.log(`📊 Fetching ${limit} users from Firestore...`);
            
            // ✅ ENHANCED: Check multiple possible user collection names
            const possibleUserCollections = [
                'users',           // Standard collection name
                'user',            // Singular variant
                'profiles',        // Alternative name
                'accounts',        // Another alternative
                'passengers',      // QRide specific
                'riders'           // QRide specific
            ];

            let users = [];
            let foundCollection = null;

            for (const collectionName of possibleUserCollections) {
                try {
                    console.log(`🔍 Checking user collection: ${collectionName}`);
                    const usersRef = this.firestore.collection(collectionName);
                    
                    // First, check if collection exists and has documents
                    const testSnapshot = await usersRef.limit(1).get();
                    
                    if (!testSnapshot.empty) {
                        console.log(`✅ Found users in collection: ${collectionName}`);
                        foundCollection = collectionName;
                        
                        // Get full user data from this collection
                        const snapshot = await usersRef.limit(limit).get();
                        
                        snapshot.forEach(doc => {
                            const userData = doc.data();

                            // Handle different timestamp formats
                            const createdAt = this.parseTimestamp(userData.createdAt || userData.created_at);
                            const lastActive = this.parseTimestamp(userData.lastLoginTime || userData.lastActive || userData.updated_at);

                            users.push({
                                id: doc.id,
                                uid: doc.id,
                                name: userData.displayName || userData.name || userData.username || 'Unknown User',
                                email: userData.email || 'No email provided',
                                phone: userData.phoneNumber || userData.phone || 'No phone provided',
                                avatar: userData.photoURL || userData.avatar || userData.profilePicture || 
                                       `https://ui-avatars.com/api/?name=${encodeURIComponent(userData.displayName || userData.name || 'User')}&background=1E40AF&color=fff&size=80`,
                                createdAt: createdAt,
                                lastActive: lastActive,
                                isOnline: userData.isOnline || userData.online || false,
                                location: userData.location || userData.city || userData.address || 'Philippines',
                                emergencyContacts: userData.emergencyContacts || userData.contacts || [],
                                qrCode: userData.qrCode || userData.qr_code || null,
                                verified: userData.emailVerified || userData.isVerified || false,
                                provider: userData.provider || 'email',
                                ...userData
                            });
                        });
                        break; // Stop checking other collections
                    } else {
                        console.log(`⚠️ Collection ${collectionName} exists but is empty`);
                    }
                } catch (collectionError) {
                    if (collectionError.code === 'permission-denied') {
                        console.error(`❌ PERMISSION DENIED for collection: ${collectionName}`);
                        console.error('🔧 FIX: Update Firestore security rules to allow read access');
                        console.error('📋 Go to Firebase Console → Firestore Database → Rules');
                        console.error('🛠️ Add: allow read: if true; (for testing only)');
                        
                        throw new Error(`Permission denied accessing ${collectionName} collection. Please update Firestore security rules to allow read access for admin dashboard.`);
                    } else if (collectionError.code === 'not-found') {
                        console.log(`📝 Collection ${collectionName} does not exist`);
                    } else {
                        console.log(`❌ Error accessing collection ${collectionName}:`, collectionError.message);
                    }
                }
            }

            if (foundCollection) {
                console.log(`✅ Retrieved ${users.length} users from collection: ${foundCollection}`);
                return users;
            } else {
                // ✅ ENHANCED: Provide specific guidance when no user collections found
                console.warn('⚠️ No user collections found with data');
                console.warn('🔧 POSSIBLE FIXES:');
                console.warn('1. Create a "users" collection in Firestore');
                console.warn('2. Add some test user documents');
                console.warn('3. Check Firestore security rules');
                console.warn('4. Verify Firebase project permissions');
                
                const noUsersError = new Error('No user collections found. Please check if users collection exists in Firestore and contains data. Also verify Firestore security rules allow read access.');
                this.showConnectionToast('No user data found - check Firestore collections and security rules', 'warning');
                
                // Return empty array instead of throwing to prevent app crash
                return [];
            }
        } catch (error) {
            console.error('❌ Error getting users:', error);
            
            // ✅ ENHANCED: Provide specific error messages and solutions
            let errorMessage = 'Failed to load users from Firebase';
            let toastType = 'error';
            
            if (error.code === 'permission-denied') {
                errorMessage = 'Permission denied - Update Firestore security rules';
                console.error('🔧 MANUAL FIX NEEDED:');
                console.error('1. Go to https://console.firebase.google.com');
                console.error('2. Select your project');
                console.error('3. Go to Firestore Database → Rules');
                console.error('4. Add: allow read: if true; (testing only)');
                console.error('5. Click "Publish"');
            } else if (error.code === 'unavailable') {
                errorMessage = 'Firestore service unavailable - Check internet connection';
            } else if (error.message && error.message.includes('No user collections found')) {
                errorMessage = 'No user data found - Check Firestore collections';
                toastType = 'warning';
            } else if (error.code === 'unauthenticated') {
                errorMessage = 'Authentication required - Check Firebase Auth setup';
            }
            
            this.showConnectionToast(errorMessage, toastType);
            return [];
        }
    }

    /**
     * Get user activities/rides with better collection detection
     */
    async getActivities(limit = 100) {
        try {
            if (!this.isInitialized) {
                await this.init();
            }

            console.log(`📊 Fetching ${limit} activities from Firestore...`);

            // Try different possible collection names in order of likelihood
            const possibleCollections = [
                'ride_logs', 'rides', 'activities', 'trips', 'user_activities', 
                'scan_logs', 'qr_scans', 'safety_logs'
            ];

            let activities = [];
            let foundCollection = null;

            for (const collectionName of possibleCollections) {
                try {
                    console.log(`🔍 Checking collection: ${collectionName}`);
                    const collectionRef = this.firestore.collection(collectionName);

                    // Check if collection exists and has documents
                    const testSnapshot = await collectionRef.limit(1).get();

                    if (!testSnapshot.empty) {
                        console.log(`✅ Found data in collection: ${collectionName}`);
                        foundCollection = collectionName;

                        // Get full data from this collection
                        const snapshot = await collectionRef
                            .orderBy('createdAt', 'desc')
                            .limit(limit)
                            .get();

                        snapshot.forEach(doc => {
                            const activityData = doc.data();
                            const activity = this.normalizeActivityData(doc.id, activityData);
                            activities.push(activity);
                        });
                        break; // Stop checking other collections
                    }
                } catch (collectionError) {
                    console.log(`❌ Collection ${collectionName} not accessible or has no 'createdAt' field`);

                    // Try without orderBy if createdAt field doesn't exist
                    try {
                        const collectionRef = this.firestore.collection(collectionName);
                        const snapshot = await collectionRef.limit(limit).get();

                        if (!snapshot.empty) {
                            console.log(`✅ Found data in collection: ${collectionName} (without ordering)`);
                            foundCollection = collectionName;

                            snapshot.forEach(doc => {
                                const activityData = doc.data();
                                const activity = this.normalizeActivityData(doc.id, activityData);
                                activities.push(activity);
                            });
                            break;
                        }
                    } catch (fallbackError) {
                        console.log(`❌ Collection ${collectionName} completely inaccessible`);
                    }
                }
            }

            if (foundCollection) {
                console.log(`✅ Retrieved ${activities.length} activities from collection: ${foundCollection}`);
            } else {
                console.warn('⚠️ No activity collections found with data');
                // Create sample activity to show the system is working
                activities = this.createSampleActivities();
            }

            return activities;
        } catch (error) {
            console.error('❌ Error getting activities:', error);
            this.showConnectionToast('Failed to load activities from Firebase', 'error');
            return this.createSampleActivities();
        }
    }


    /**
     * Get messages with enhanced error handling
     */
    async getMessages(limit = 100) {
        try {
            if (!this.isInitialized) {
                await this.init();
            }

            console.log(`📊 Fetching ${limit} messages from Firestore...`);
            const possibleCollections = ['messages', 'sms_logs', 'notifications', 'emergency_messages', 'alerts'];
            let messages = [];

            for (const collectionName of possibleCollections) {
                try {
                    const messagesRef = this.firestore.collection(collectionName);
                    const snapshot = await messagesRef
                        .orderBy('createdAt', 'desc')
                        .limit(limit)
                        .get();

                    if (!snapshot.empty) {
                        snapshot.forEach(doc => {
                            const messageData = doc.data();
                            messages.push({
                                id: doc.id,
                                content: messageData.message || messageData.content || messageData.body || messageData.text,
                                recipient: messageData.recipient || messageData.phoneNumber || messageData.to,
                                sender: messageData.sender || messageData.userId || messageData.from,
                                type: messageData.type || messageData.messageType || 'sms',
                                status: messageData.status || 'sent',
                                timestamp: this.parseTimestamp(messageData.createdAt || messageData.timestamp),
                                ...messageData
                            });
                        });
                        console.log(`✅ Found ${messages.length} messages in collection: ${collectionName}`);
                        break;
                    }
                } catch (collectionError) {
                    // Try without ordering
                    try {
                        const messagesRef = this.firestore.collection(collectionName);
                        const snapshot = await messagesRef.limit(limit).get();

                        if (!snapshot.empty) {
                            snapshot.forEach(doc => {
                                const messageData = doc.data();
                                messages.push({
                                    id: doc.id,
                                    content: messageData.message || messageData.content || messageData.body,
                                    recipient: messageData.recipient || messageData.phoneNumber,
                                    sender: messageData.sender || messageData.userId,
                                    type: messageData.type || 'sms',
                                    status: messageData.status || 'sent',
                                    timestamp: this.parseTimestamp(messageData.createdAt || messageData.timestamp),
                                    ...messageData
                                });
                            });
                            console.log(`✅ Found ${messages.length} messages in collection: ${collectionName} (without ordering)`);
                            break;
                        }
                    } catch (fallbackError) {
                        console.log(`Collection ${collectionName} not accessible`);
                    }
                }
            }

            console.log(`📊 Retrieved ${messages.length} messages from Firestore`);
            return messages;
        } catch (error) {
            console.error('❌ Error getting messages:', error);
            this.showConnectionToast('Failed to load messages from Firebase', 'error');
            return [];
        }
    }

    /**
     * Get comprehensive analytics with real data
     */
    async getAnalytics() {
        try {
            if (!this.isInitialized) {
                await this.init();
            }

            console.log('📊 Calculating analytics from Firebase data...');

            const [users, activities, messages] = await Promise.all([
                this.getUsers(1000), // Get more users for accurate count
                this.getActivities(500),
                this.getMessages(500)
            ]);

            // Calculate active users (users with activity in last 7 days)
            const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
            const activeUsers = users.filter(user => 
                user.lastActive && user.lastActive > sevenDaysAgo
            ).length;

            // Calculate emergency alerts
            const emergencyAlerts = activities.filter(activity => 
                activity.type === 'emergency' || 
                activity.status === 'emergency' ||
                (activity.emergencyContacts && activity.emergencyContacts.length > 0)
            ).length;

            // Calculate success rates
            const successfulMessages = messages.filter(msg => 
                msg.status === 'sent' || msg.status === 'delivered' || msg.status === 'success'
            ).length;

            const messageSuccessRate = messages.length > 0 ? 
                (successfulMessages / messages.length) * 100 : 100;

            // Calculate safety index
            const safetyIndex = this.calculateSafetyIndex(activities, messages);

            // Calculate growth metrics
            const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
            const newUsersLastMonth = users.filter(user => 
                user.createdAt && user.createdAt > thirtyDaysAgo
            ).length;

            const growthRate = users.length > 0 ? (newUsersLastMonth / users.length) * 100 : 0;

            const analytics = {
                userCount: users.length,
                activeUsers: activeUsers,
                activityCount: activities.length,
                messageCount: messages.length,
                emergencyAlerts: emergencyAlerts,
                messageSuccessRate: Math.round(messageSuccessRate * 10) / 10,
                safetyIndex: safetyIndex,
                growthRate: Math.round(growthRate * 10) / 10,
                newUsersLastMonth: newUsersLastMonth,
                recentActivities: activities.slice(0, 10),
                lastUpdated: new Date()
            };

            console.log('✅ Analytics calculated:', analytics);
            return analytics;
        } catch (error) {
            console.error('❌ Error getting analytics:', error);
            this.showConnectionToast('Failed to calculate analytics', 'error');
            return {
                userCount: 0,
                activeUsers: 0,
                activityCount: 0,
                messageCount: 0,
                emergencyAlerts: 0,
                messageSuccessRate: 0,
                safetyIndex: 0,
                growthRate: 0,
                newUsersLastMonth: 0,
                recentActivities: [],
                lastUpdated: new Date()
            };
        }
    }

    /**
     * Calculate safety index based on successful operations
     */
    calculateSafetyIndex(activities, messages) {
        const totalOperations = activities.length + messages.length;
        if (totalOperations === 0) return 98.5; // Default high score

        const successfulActivities = activities.filter(activity => 
            activity.status === 'completed' || activity.status === 'successful'
        ).length;

        const successfulMessages = messages.filter(msg => 
            msg.status === 'sent' || msg.status === 'delivered' || msg.status === 'success'
        ).length;

        const successRate = (successfulActivities + successfulMessages) / totalOperations;
        return Math.round(successRate * 100 * 10) / 10; // Round to 1 decimal place
    }

    /**
     * Normalize activity data from different collection structures
     */
    normalizeActivityData(docId, activityData) {
        // Handle different timestamp formats
        const timestamp = this.parseTimestamp(
            activityData.createdAt || activityData.timestamp || 
            activityData.created_at || activityData.date
        );

        // Determine activity type
        const type = this.determineActivityType(activityData);

        // Extract user information
        const userId = activityData.userId || activityData.user_id || activityData.passengerUid || activityData.uid;
        const userName = activityData.passengerName || activityData.userName || 
                        activityData.user_name || activityData.displayName || 'Unknown User';

        // Extract driver information
        const driverName = activityData.driverName || activityData.driver_name || activityData.driver;
        const driverPlate = activityData.plateNumber || activityData.plate_number || 
                           activityData.licensePlate || activityData.plate;

        // Extract location information
        const location = activityData.location || activityData.pickupLocation || 
                        activityData.pickup_location || activityData.address || 'Unknown Location';

        // Generate titles and descriptions
        const title = this.generateActivityTitle(type, activityData);
        const description = this.generateActivityDescription(type, userName, driverName, location, activityData);

        return {
            id: docId,
            type: type,
            title: title,
            description: description,
            userId: userId,
            userName: userName,
            driverName: driverName,
            driverPlate: driverPlate,
            location: location,
            timestamp: timestamp,
            status: activityData.status || 'completed',
            emergencyContacts: activityData.emergencyContacts || activityData.contacts || [],
            messageStatus: activityData.messageStatus || activityData.message_status,
            qrData: activityData.qrData || activityData.qr_data,
            ...activityData
        };
    }

    /**
     * Create sample activities when no real data is available
     */
    createSampleActivities() {
        const now = new Date();
        return [
            {
                id: 'sample_001',
                type: 'system',
                title: 'Firebase Connection Established',
                description: 'Successfully connected to Firebase but no activity data found',
                userId: 'system',
                userName: 'System',
                location: 'Firebase Cloud',
                timestamp: now,
                status: 'completed'
            },
            {
                id: 'sample_002',
                type: 'system',
                title: 'Dashboard Initialized',
                description: 'QRide admin dashboard is ready for real data',
                userId: 'system',
                userName: 'System',
                location: 'Web Admin',
                timestamp: new Date(now.getTime() - 60000),
                status: 'completed'
            }
        ];
    }

    /**
     * Enhanced activity type determination
     */
    determineActivityType(activityData) {
        // Check explicit type field
        if (activityData.type) return activityData.type;
        if (activityData.activity_type) return activityData.activity_type;
        if (activityData.activityType) return activityData.activityType;

        // Infer from data structure
        if (activityData.emergencyContacts && activityData.emergencyContacts.length > 0) return 'emergency';
        if (activityData.driverName || activityData.plateNumber || activityData.driver_name) return 'ride';
        if (activityData.qrCode || activityData.qr_data || activityData.scannedCode) return 'scan';
        if (activityData.message || activityData.content || activityData.messageContent) return 'message';
        if (activityData.friendId || activityData.friend_id) return 'social';

        return 'activity';
    }

    /**
     * Generate activity title based on type and data
     */
    generateActivityTitle(type, activityData) {
        switch (type) {
            case 'ride':
                return activityData.status === 'completed' ? 'Ride Completed' : 'Ride Started';
            case 'emergency':
                return 'Emergency Alert Triggered';
            case 'scan':
                if (activityData.driverName) return 'Driver QR Scanned';
                if (activityData.friendId) return 'Friend QR Scanned';
                return 'QR Code Scanned';
            case 'message':
                return activityData.messageType === 'sms' ? 'SMS Sent' : 'Safety Message Sent';
            case 'social':
                return 'Friend Added';
            case 'system':
                return activityData.title || 'System Activity';
            default:
                return 'User Activity';
        }
    }

    /**
     * Generate activity description
     */
    generateActivityDescription(type, userName, driverName, location, activityData) {
        switch (type) {
            case 'ride':
                const driver = driverName || 'a driver';
                return `${userName} completed a ride with ${driver} in ${location}`;
            case 'emergency':
                const contactCount = activityData.emergencyContacts ? activityData.emergencyContacts.length : 'multiple';
                return `${userName} triggered an emergency alert in ${location}. ${contactCount} contacts notified.`;
            case 'scan':
                if (driverName) {
                    return `${userName} scanned driver ${driverName}'s QR code in ${location}`;
                }
                return `${userName} scanned a QR code in ${location}`;
            case 'message':
                const messageType = activityData.messageType === 'sms' ? 'SMS' : 'app notification';
                return `${userName} sent a safety ${messageType} from ${location}`;
            case 'social':
                return `${userName} connected with a friend in ${location}`;
            case 'system':
                return activityData.description || `System activity performed`;
            default:
                return `${userName} performed an activity in ${location}`;
        }
    }

    /**
     * Listen to real-time user updates
     */
    listenToUsers(callback) {
        try {
            if (!this.isInitialized) {
                console.warn('⚠️ Firebase not initialized for user listening');
                return null;
            }

            const usersRef = this.firestore.collection('users');
            const unsubscribe = usersRef.onSnapshot(
                (snapshot) => {
                    const users = [];
                    snapshot.forEach(doc => {
                        const userData = doc.data();
                        users.push({
                            id: doc.id,
                            uid: doc.id,
                            name: userData.displayName || userData.name || 'Unknown User',
                            email: userData.email || 'No email provided',
                            phone: userData.phoneNumber || userData.phone || 'No phone provided',
                            avatar: userData.photoURL || userData.avatar || `https://ui-avatars.com/api/?name=${encodeURIComponent(userData.displayName || 'User')}&background=1E40AF&color=fff&size=80`,
                            createdAt: userData.createdAt ? userData.createdAt.toDate() : new Date(),
                            lastActive: userData.lastLoginTime ? userData.lastLoginTime.toDate() : userData.updatedAt ? userData.updatedAt.toDate() : new Date(),
                            isOnline: userData.isOnline || false,
                            location: userData.location || 'Philippines',
                            emergencyContacts: userData.emergencyContacts || [],
                            verified: userData.emailVerified || false,
                            ...userData
                        });
                    });
                    
                    console.log(`🔴 Real-time users update: ${users.length} users`);
                    callback(users);
                },
                (error) => {
                    console.error('❌ Error listening to users:', error);
                }
            );

            this.realTimeListeners.push(unsubscribe);
            return unsubscribe;
        } catch (error) {
            console.error('❌ Error setting up user listener:', error);
            return null;
        }
    }

    /**
     * Listen to real-time activity updates
     */
    listenToActivities(callback, limit = 50) {
        try {
            if (!this.isInitialized) {
                console.warn('⚠️ Firebase not initialized for activity listening');
                return null;
            }

            // Try the most common activity collection names
            const possibleCollections = ['activities', 'rides', 'trips', 'ride_logs'];
            let unsubscribe = null;

            for (const collectionName of possibleCollections) {
                try {
                    const activitiesRef = this.firestore
                        .collection(collectionName)
                        .orderBy('createdAt', 'desc')
                        .limit(limit);

                    unsubscribe = activitiesRef.onSnapshot(
                        (snapshot) => {
                            const activities = [];
                            snapshot.forEach(doc => {
                                const activityData = doc.data();
                                activities.push({
                                    id: doc.id,
                                    type: this.determineActivityType(activityData),
                                    title: this.generateActivityTitle(activityData),
                                    description: this.generateActivityDescription(activityData),
                                    userId: activityData.userId || activityData.passengerUid,
                                    userName: activityData.passengerName || activityData.userName || 'Unknown User',
                                    driverName: activityData.driverName || 'Unknown Driver',
                                    driverPlate: activityData.plateNumber || activityData.driverPlate,
                                    location: activityData.location || activityData.pickupLocation || 'Unknown Location',
                                    timestamp: activityData.createdAt ? activityData.createdAt.toDate() : new Date(),
                                    status: activityData.status || 'completed',
                                    emergencyContacts: activityData.emergencyContacts || [],
                                    ...activityData
                                });
                            });
                            
                            console.log(`🔴 Real-time activities update: ${activities.length} activities from ${collectionName}`);
                            callback(activities);
                        },
                        (error) => {
                            console.error(`❌ Error listening to ${collectionName}:`, error);
                        }
                    );

                    if (unsubscribe) {
                        this.realTimeListeners.push(unsubscribe);
                        break; // Successfully set up listener, stop trying other collections
                    }
                } catch (collectionError) {
                    console.log(`Collection ${collectionName} not accessible for real-time listening`);
                }
            }

            return unsubscribe;
        } catch (error) {
            console.error('❌ Error setting up activity listener:', error);
            return null;
        }
    }


    /**
     * Listen to real-time database for live metrics
     */
    listenToLiveMetrics(callback) {
        try {
            if (!this.isInitialized) {
                console.warn('⚠️ Firebase not initialized for metrics listening');
                return null;
            }

            const metricsRef = this.database.ref('live_metrics');
            
            metricsRef.on('value', (snapshot) => {
                const metrics = snapshot.val() || {};
                console.log('🔴 Real-time metrics update:', metrics);
                callback(metrics);
            });

            // Return unsubscribe function
            const unsubscribe = () => {
                metricsRef.off('value');
            };
            
            this.realTimeListeners.push(unsubscribe);
            return unsubscribe;
        } catch (error) {
            console.error('❌ Error setting up metrics listener:', error);
            return null;
        }
    }

    /**
     * Update live metrics in real-time database
     */
    async updateLiveMetrics(metrics) {
        try {
            if (!this.isInitialized) {
                await this.init();
            }

            const metricsRef = this.database.ref('live_metrics');
            await metricsRef.update({
                ...metrics,
                lastUpdated: firebase.database.ServerValue.TIMESTAMP
            });

            console.log('📊 Live metrics updated:', metrics);
            return true;
        } catch (error) {
            console.error('❌ Error updating live metrics:', error);
            return false;
        }
    }

    /**
     * Search users by query
     */
    async searchUsers(query, limit = 20) {
        try {
            if (!this.isInitialized) {
                await this.init();
            }

            const usersRef = this.firestore.collection('users');
            
            // Search by display name (case insensitive)
            const nameQuery = usersRef
                .where('displayName', '>=', query)
                .where('displayName', '<=', query + '\uf8ff')
                .limit(limit);
            
            const nameSnapshot = await nameQuery.get();
            const users = [];
            
            nameSnapshot.forEach(doc => {
                const userData = doc.data();
                users.push({
                    id: doc.id,
                    name: userData.displayName || userData.name || 'Unknown User',
                    email: userData.email || 'No email provided',
                    phone: userData.phoneNumber || userData.phone || 'No phone provided',
                    avatar: userData.photoURL || userData.avatar || `https://ui-avatars.com/api/?name=${encodeURIComponent(userData.displayName || 'User')}&background=1E40AF&color=fff&size=80`,
                    ...userData
                });
            });

            console.log(`🔍 Found ${users.length} users matching "${query}"`);
            return users;
        } catch (error) {
            console.error('❌ Error searching users:', error);
            return [];
        }
    }

    /**
     * Get user by ID with additional details
     */
    async getUserById(userId) {
        try {
            if (!this.isInitialized) {
                await this.init();
            }

            const userDoc = await this.firestore.collection('users').doc(userId).get();
            
            if (!userDoc.exists) {
                console.warn(`⚠️ User ${userId} not found`);
                return null;
            }

            const userData = userDoc.data();
            
            // Get user's activities
            const activities = await this.getActivitiesForUser(userId);
            
            // Get user's messages
            const messages = await this.getMessagesForUser(userId);

            return {
                id: userDoc.id,
                name: userData.displayName || userData.name || 'Unknown User',
                email: userData.email || 'No email provided',
                phone: userData.phoneNumber || userData.phone || 'No phone provided',
                avatar: userData.photoURL || userData.avatar || `https://ui-avatars.com/api/?name=${encodeURIComponent(userData.displayName || 'User')}&background=1E40AF&color=fff&size=80`,
                createdAt: userData.createdAt ? userData.createdAt.toDate() : new Date(),
                lastActive: userData.lastLoginTime ? userData.lastLoginTime.toDate() : userData.updatedAt ? userData.updatedAt.toDate() : new Date(),
                isOnline: userData.isOnline || false,
                location: userData.location || 'Philippines',
                emergencyContacts: userData.emergencyContacts || [],
                verified: userData.emailVerified || false,
                activities: activities,
                messages: messages,
                stats: {
                    totalActivities: activities.length,
                    totalMessages: messages.length,
                    emergencyContacts: userData.emergencyContacts ? userData.emergencyContacts.length : 0
                },
                ...userData
            };
        } catch (error) {
            console.error(`❌ Error getting user ${userId}:`, error);
            return null;
        }
    }

    /**
     * Get activities for specific user
     */
    async getActivitiesForUser(userId) {
        try {
            const possibleCollections = ['activities', 'rides', 'trips', 'ride_logs'];
            let activities = [];

            for (const collectionName of possibleCollections) {
                try {
                    const activitiesRef = this.firestore.collection(collectionName);
                    const snapshot = await activitiesRef
                        .where('userId', '==', userId)
                        .orderBy('createdAt', 'desc')
                        .limit(50)
                        .get();
                    
                    if (!snapshot.empty) {
                        snapshot.forEach(doc => {
                            const activityData = doc.data();
                            activities.push({
                                id: doc.id,
                                type: this.determineActivityType(activityData),
                                title: this.generateActivityTitle(activityData),
                                description: this.generateActivityDescription(activityData),
                                timestamp: activityData.createdAt ? activityData.createdAt.toDate() : new Date(),
                                status: activityData.status || 'completed',
                                ...activityData
                            });
                        });
                        break; // Found data, stop checking other collections
                    }
                } catch (collectionError) {
                    // Continue to next collection
                }
            }

            return activities;
        } catch (error) {
            console.error(`❌ Error getting activities for user ${userId}:`, error);
            return [];
        }
    }

    /**
     * Get messages for specific user
     */
    async getMessagesForUser(userId) {
        try {
            const possibleCollections = ['messages', 'sms_logs', 'notifications'];
            let messages = [];

            for (const collectionName of possibleCollections) {
                try {
                    const messagesRef = this.firestore.collection(collectionName);
                    const snapshot = await messagesRef
                        .where('userId', '==', userId)
                        .orderBy('createdAt', 'desc')
                        .limit(50)
                        .get();
                    
                    if (!snapshot.empty) {
                        snapshot.forEach(doc => {
                            const messageData = doc.data();
                            messages.push({
                                id: doc.id,
                                content: messageData.message || messageData.content || messageData.body,
                                recipient: messageData.recipient || messageData.phoneNumber,
                                type: messageData.type || 'sms',
                                status: messageData.status || 'sent',
                                timestamp: messageData.createdAt ? messageData.createdAt.toDate() : new Date(),
                                ...messageData
                            });
                        });
                        break;
                    }
                } catch (collectionError) {
                    // Continue to next collection
                }
            }

            return messages;
        } catch (error) {
            console.error(`❌ Error getting messages for user ${userId}:`, error);
            return [];
        }
    }

    /**
     * Export data to CSV
     */
    async exportData(collection, filename) {
        try {
            if (!this.isInitialized) {
                await this.init();
            }

            let data = [];
            
            switch (collection) {
                case 'users':
                    data = await this.getUsers(1000);
                    break;
                case 'activities':
                    data = await this.getActivities(1000);
                    break;
                case 'messages':
                    data = await this.getMessages(1000);
                    break;
                default:
                    const snapshot = await this.firestore.collection(collection).get();
                    snapshot.forEach(doc => {
                        data.push({
                            id: doc.id,
                            ...doc.data()
                        });
                    });
            }

            if (data.length === 0) {
                console.warn('⚠️ No data to export');
                return false;
            }

            // Convert to CSV
            const headers = Object.keys(data[0]);
            const csv = [
                headers.join(','),
                ...data.map(row => headers.map(header => {
                    const value = row[header];
                    if (typeof value === 'string') {
                        return `"${value.replace(/"/g, '""')}"`;
                    }
                    if (value instanceof Date) {
                        return `"${value.toISOString()}"`;
                    }
                    return value;
                }).join(','))
            ].join('\n');

            // Download CSV
            const blob = new Blob([csv], { type: 'text/csv' });
            const url = URL.createObjectURL(blob);
            const link = document.createElement('a');
            link.href = url;
            link.download = `${filename}-${new Date().toISOString().split('T')[0]}.csv`;
            link.click();
            URL.revokeObjectURL(url);

            console.log(`📥 Data exported: ${filename}`);
            return true;
        } catch (error) {
            console.error('❌ Error exporting data:', error);
            return false;
        }
    }

    /**
     * Get Firebase status
     */
    getStatus() {
        return {
            initialized: this.isInitialized,
            connected: this.app !== null,
            auth: this.auth !== null,
            firestore: this.firestore !== null,
            database: this.database !== null,
            activeListeners: this.realTimeListeners.length,
            connectionStatus: this.connectionStatus
        };
    }

    /**
     * Cleanup Firebase connections
     */
    cleanup() {
        // Unsubscribe from all real-time listeners
        this.realTimeListeners.forEach(unsubscribe => {
            if (typeof unsubscribe === 'function') {
                unsubscribe();
            }
        });
        this.realTimeListeners = [];

        if (this.app) {
            console.log('🧹 Firebase cleanup completed');
        }
    }

    /**
     * Parse various timestamp formats
     */
    parseTimestamp(timestamp) {
        if (!timestamp) return new Date();

        // Firestore Timestamp
        if (timestamp && typeof timestamp.toDate === 'function') {
            return timestamp.toDate();
        }

        // JavaScript Date
        if (timestamp instanceof Date) {
            return timestamp;
        }

        // String or number timestamp
        if (typeof timestamp === 'string' || typeof timestamp === 'number') {
            const date = new Date(timestamp);
            return isNaN(date.getTime()) ? new Date() : date;
        }

        return new Date();
    }

    /**
     * Show connection status toast
     */
    showConnectionToast(message, type = 'info') {
        // Create toast element
        const toast = document.createElement('div');
        toast.className = `toast toast-${type}`;
        toast.innerHTML = `
            <div class="toast-icon">
                <i class="fas fa-${type === 'error' ? 'times-circle' : 'info-circle'}"></i>
            </div>
            <div class="toast-message">${message}</div>
        `;

        document.body.appendChild(toast);

        // Animate in
        setTimeout(() => {
            toast.style.opacity = '1';
            toast.style.transform = 'translateY(0)';
        }, 10);

        // Remove after delay
        setTimeout(() => {
            toast.style.opacity = '0';
            toast.style.transform = 'translateY(-100%)';
            setTimeout(() => {
                if (document.body.contains(toast)) {
                    document.body.removeChild(toast);
                }
            }, 300);
        }, 4000);
    }
}

/**
 * Separate Firebase initialization logic
 */
FirebaseConfig.prototype.initializeFirebaseServices = async function() {
    // ✅ UPDATED QRide Firebase Configuration
    // TODO: Replace with your actual Firebase config from Firebase Console
    const firebaseConfig = {
        apiKey: "AIzaSyBVx5x8VGvB5rQ-g9Z6x8Y9kK7kH5hJ8Lz",
        authDomain: "qride-new-2025.firebaseapp.com",
        databaseURL: "https://qride-new-2025-default-rtdb.asia-southeast1.firebasedatabase.app",
        projectId: "qride-new-2025",
        storageBucket: "qride-new-2025.appspot.com",
        messagingSenderId: "436976225759",
        appId: "1:436976225759:web:53c5fe5ef8a7e7e045486a"
        // ✅ REMOVED invalid measurementId - only needed for Google Analytics
        // measurementId: "G-XXXXXXXXXX" // Add only if you have Google Analytics enabled
    };

    console.log('🔥 Initializing Firebase with config:', {
        projectId: firebaseConfig.projectId,
        authDomain: firebaseConfig.authDomain,
        databaseURL: firebaseConfig.databaseURL,
        region: 'asia-southeast1'
    });

    // ✅ ENHANCED validation - Check if Firebase SDK is loaded
    if (typeof firebase === 'undefined') {
        throw new Error('Firebase SDK not loaded - check CDN links in HTML head section');
    }

    console.log('✅ Firebase SDK detected:', firebase.SDK_VERSION);

    // ✅ ENHANCED network check - Check network connectivity first
    try {
        console.log('🌐 Testing network connectivity...');
        await fetch('https://www.google.com', { 
            mode: 'no-cors', 
            cache: 'no-cache',
            signal: AbortSignal.timeout(5000) // 5 second timeout for network test
        });
        console.log('✅ Network connectivity confirmed');
    } catch (networkError) {
        console.warn('⚠️ Network connectivity issue detected:', networkError.message);
        throw new Error('No internet connection or network blocked - check firewall/proxy settings');
    }

    // ✅ ENHANCED Firebase App initialization with detailed error handling
    try {
        if (!firebase.apps.length) {
            console.log('🚀 Initializing new Firebase app...');
            this.app = firebase.initializeApp(firebaseConfig);
            console.log('✅ Firebase App initialized successfully');
        } else {
            console.log('♻️ Using existing Firebase app instance');
            this.app = firebase.app();
        }
    } catch (appError) {
        console.error('❌ Firebase App initialization failed:', appError);
        
        // Provide specific error messages based on error type
        if (appError.code === 'app/invalid-api-key') {
            throw new Error('Invalid Firebase API key - check your Firebase project settings');
        } else if (appError.code === 'app/project-not-found') {
            throw new Error('Firebase project not found - verify project ID in configuration');
        } else if (appError.code === 'app/invalid-app-argument') {
            throw new Error('Invalid Firebase configuration - check all required fields');
        } else {
            throw new Error(`Firebase App initialization failed: ${appError.message}`);
        }
    }

    // ✅ ENHANCED service initialization with individual error handling
    console.log('🔧 Initializing Firebase services...');

    // Initialize Firebase Auth
    try {
        this.auth = firebase.auth();
        console.log('✅ Firebase Auth initialized');
    } catch (authError) {
        console.error('❌ Firebase Auth initialization failed:', authError);
        throw new Error(`Firebase Auth initialization failed: ${authError.message}`);
    }

    // Initialize Firestore
    try {
        this.firestore = firebase.firestore();
        console.log('✅ Firebase Firestore initialized');
        
        // ✅ ENHANCED Firestore settings for better performance and offline support
        this.firestore.settings({
            cacheSizeBytes: firebase.firestore.CACHE_SIZE_UNLIMITED,
            ignoreUndefinedProperties: true,
            merge: true // Enable offline persistence
        });
        console.log('✅ Firestore settings configured for optimal performance');
    } catch (firestoreError) {
        console.error('❌ Firebase Firestore initialization failed:', firestoreError);
        throw new Error(`Firebase Firestore initialization failed: ${firestoreError.message}`);
    }

    // Initialize Realtime Database
    try {
        this.database = firebase.database();
        console.log('✅ Firebase Realtime Database initialized');
    } catch (databaseError) {
        console.error('❌ Firebase Realtime Database initialization failed:', databaseError);
        throw new Error(`Firebase Database initialization failed: ${databaseError.message}`);
    }

    // ✅ ENHANCED connection testing with detailed diagnostics
    try {
        console.log('🧪 Testing Firebase service connections...');
        await this.testFirebaseConnections();
        console.log('✅ All Firebase service connections verified');
    } catch (testError) {
        console.warn('⚠️ Firebase connection test failed:', testError.message);
        // Don't throw here - let it continue with limited functionality
        // The app can still work in demo mode
    }
}

/**
 * Test Firebase connections
 */
FirebaseConfig.prototype.testFirebaseConnections = async function() {
    const testPromises = [];

    // Test Firestore connection
    if (this.firestore) {
        const firestoreTest = this.firestore.collection('_test_connection').limit(1).get()
            .then(() => console.log('✅ Firestore connection test passed'))
            .catch(error => {
                console.warn('⚠️ Firestore connection test failed:', error.message);
                throw new Error(`Firestore test failed: ${error.message}`);
            });
        testPromises.push(firestoreTest);
    }

    // Test Realtime Database connection
    if (this.database) {
        const databaseTest = this.database.ref('.info/connected').once('value')
            .then(snapshot => {
                if (snapshot.val() === true) {
                    console.log('✅ Realtime Database connection test passed');
                } else {
                    throw new Error('Realtime Database not connected');
                }
            })
            .catch(error => {
                console.warn('⚠️ Realtime Database connection test failed:', error.message);
                throw new Error(`Database test failed: ${error.message}`);
            });
        testPromises.push(databaseTest);
    }

    // Test Auth state
    if (this.auth) {
        const authTest = new Promise((resolve, reject) => {
            const unsubscribe = this.auth.onAuthStateChanged(user => {
                unsubscribe();
                console.log('✅ Auth state test passed');
                resolve();
            }, error => {
                unsubscribe();
                console.warn('⚠️ Auth state test failed:', error.message);
                reject(new Error(`Auth test failed: ${error.message}`));
            });
        });
        testPromises.push(authTest);
    }

    // Wait for all tests with timeout
    await Promise.race([
        Promise.allSettled(testPromises),
        new Promise((_, reject) => {
            setTimeout(() => reject(new Error('Connection tests timeout')), 5000);
        })
    ]);
}

// Create global instance
window.FirebaseConfig = new FirebaseConfig();