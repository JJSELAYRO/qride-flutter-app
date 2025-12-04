// 👥 QRide User Management - Firebase-Powered User Administration
class UserManagement {
    constructor() {
        this.users = [];
        this.filteredUsers = [];
        this.totalUsers = 0;
        this.currentPage = 1;
        this.usersPerPage = 10;
        this.currentFilter = 'all';
        this.currentSearch = '';
        this.isInitialized = false;
        this.firebaseListeners = [];
        
        console.log('👥 UserManagement initialized');
    }

    /**
     * Initialize User Management system
     */
    async init() {
        try {
            console.log('👥 Initializing UserManagement...');
            
            // Wait for DOM
            if (document.readyState === 'loading') {
                await new Promise(resolve => {
                    document.addEventListener('DOMContentLoaded', resolve);
                });
            }

            // Wait for Firebase
            if (!window.FirebaseConfig || !window.FirebaseConfig.isInitialized) {
                console.log('⏳ Waiting for Firebase...');
                await new Promise(resolve => {
                    const checkFirebase = () => {
                        if (window.FirebaseConfig && window.FirebaseConfig.isInitialized) {
                            resolve();
                        } else {
                            setTimeout(checkFirebase, 500);
                        }
                    };
                    checkFirebase();
                });
            }

            // Load users from Firebase
            await this.loadUsersFromFirebase();
            
            // Setup real-time listeners
            this.setupFirebaseListeners();
            
            // Setup UI event listeners
            this.setupEventListeners();
            
            // Initial render
            this.renderUserTable();
            this.renderPagination();
            
            this.isInitialized = true;
            console.log('✅ UserManagement initialized successfully');
            
            return true;
        } catch (error) {
            console.error('❌ UserManagement initialization failed:', error);
            return false;
        }
    }

    /**
     * Load users from Firebase with comprehensive data
     */
    async loadUsersFromFirebase() {
        try {
            console.log('📊 Loading users from Firebase...');
            
            const firebaseUsers = await window.FirebaseConfig.getUsers(1000);
            
            if (!firebaseUsers || firebaseUsers.length === 0) {
                console.warn('⚠️ No users found in Firebase');
                this.users = [];
                this.totalUsers = 0;
                this.filteredUsers = [];
                return;
            }

            // Enhanced user data processing
            this.users = await Promise.all(firebaseUsers.map(async (user) => {
                // Get additional user details
                const userDetails = await this.getUserDetailsFromFirebase(user.id);
                
                // Calculate user metrics
                const metrics = this.calculateUserMetrics(user, userDetails);
                
                return {
                    id: user.id,
                    uid: user.uid,
                    name: user.name,
                    email: user.email,
                    phone: user.phone,
                    avatar: user.avatar,
                    location: user.location,
                    createdAt: user.createdAt,
                    lastActive: user.lastActive,
                    isOnline: user.isOnline,
                    verified: user.verified,
                    provider: user.provider,
                    emergencyContacts: user.emergencyContacts,
                    
                    // Enhanced metrics
                    status: this.calculateUserStatus(user),
                    safetyScore: metrics.safetyScore,
                    totalActivities: metrics.totalActivities,
                    totalMessages: metrics.totalMessages,
                    totalScans: metrics.totalScans,
                    emergencyContactCount: user.emergencyContacts ? user.emergencyContacts.length : 0,
                    isPremium: metrics.isPremium,
                    rating: metrics.rating,
                    lastActivityType: metrics.lastActivityType,
                    
                    // Additional details
                    activities: userDetails.activities || [],
                    messages: userDetails.messages || [],
                    profileComplete: this.checkProfileCompleteness(user)
                };
            }));

            this.totalUsers = this.users.length;
            this.filteredUsers = [...this.users];
            
            console.log(`✅ Loaded ${this.users.length} users from Firebase`);
        } catch (error) {
            console.error('❌ Error loading users from Firebase:', error);
            this.users = [];
            this.totalUsers = 0;
            this.filteredUsers = [];
        }
    }

    /**
     * Get detailed user information from Firebase
     */
    async getUserDetailsFromFirebase(userId) {
        try {
            if (!window.FirebaseConfig) return { activities: [], messages: [] };
            
            const userDetails = await window.FirebaseConfig.getUserById(userId);
            return userDetails || { activities: [], messages: [] };
        } catch (error) {
            console.warn(`Could not load details for user ${userId}:`, error);
            return { activities: [], messages: [] };
        }
    }

    /**
     * Calculate comprehensive user metrics
     */
    calculateUserMetrics(user, userDetails) {
        const activities = userDetails.activities || [];
        const messages = userDetails.messages || [];
        
        // Calculate safety score
        let safetyScore = 85; // Base score
        
        // Add points for verification
        if (user.verified) safetyScore += 5;
        
        // Add points for emergency contacts
        const contactCount = user.emergencyContacts ? user.emergencyContacts.length : 0;
        safetyScore += Math.min(contactCount * 3, 10);
        
        // Add points for activity success rate
        if (activities.length > 0) {
            const successfulActivities = activities.filter(a => a.status === 'completed' || a.status === 'success').length;
            const successRate = successfulActivities / activities.length;
            safetyScore += successRate * 5;
        }
        
        safetyScore = Math.min(Math.round(safetyScore), 100);
        
        // Calculate if premium (has multiple emergency contacts and recent activity)
        const isPremium = contactCount >= 2 && activities.length > 5;
        
        // Calculate rating based on reliability
        let rating = 4.0;
        if (activities.length > 10) rating += 0.3;
        if (contactCount >= 3) rating += 0.2;
        if (user.verified) rating += 0.2;
        if (messages.length > 0) {
            const successfulMessages = messages.filter(m => m.status === 'sent' || m.status === 'delivered').length;
            if (messages.length > 0) {
                rating += (successfulMessages / messages.length) * 0.3;
            }
        }
        rating = Math.min(rating, 5.0);
        
        // Get last activity type
        const lastActivityType = activities.length > 0 ? activities[0].type : 'none';
        
        return {
            safetyScore,
            totalActivities: activities.length,
            totalMessages: messages.length,
            totalScans: activities.filter(a => a.type === 'scan' || a.type === 'ride').length,
            isPremium,
            rating: rating.toFixed(1),
            lastActivityType
        };
    }

    /**
     * Calculate user online status
     */
    calculateUserStatus(user) {
        if (user.isOnline) return 'online';
        
        if (!user.lastActive) return 'offline';
        
        const now = new Date();
        const lastActive = new Date(user.lastActive);
        const diffHours = (now - lastActive) / (1000 * 60 * 60);
        
        if (diffHours < 24) return 'away';
        return 'offline';
    }

    /**
     * Check if user profile is complete
     */
    checkProfileCompleteness(user) {
        const requiredFields = ['name', 'email', 'phone'];
        const optionalFields = ['avatar', 'location'];
        
        const requiredComplete = requiredFields.every(field => user[field] && user[field] !== 'No email provided' && user[field] !== 'No phone provided');
        const optionalComplete = optionalFields.some(field => user[field] && user[field] !== '');
        
        return requiredComplete && optionalComplete;
    }

    /**
     * Process Firebase user data into our format
     */
    processFirebaseUser(firebaseUser) {
        const now = new Date();
        const oneDayAgo = new Date(now.getTime() - 24 * 60 * 60 * 1000);
        const oneWeekAgo = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
        
        // Determine user status
        let status = 'offline';
        if (firebaseUser.isOnline) {
            status = 'online';
        } else if (firebaseUser.lastActive && firebaseUser.lastActive > oneDayAgo) {
            status = 'online';
        } else if (firebaseUser.lastActive && firebaseUser.lastActive > oneWeekAgo) {
            status = 'away';
        }

        // Calculate safety score
        const safetyScore = this.calculateSafetyScore(firebaseUser);
        
        // Determine if premium user
        const isPremium = firebaseUser.emergencyContacts && firebaseUser.emergencyContacts.length >= 2;
        
        return {
            id: firebaseUser.id,
            name: firebaseUser.name,
            email: firebaseUser.email,
            phone: firebaseUser.phone,
            avatar: firebaseUser.avatar,
            status: status,
            location: firebaseUser.location,
            safetyScore: safetyScore,
            joinDate: firebaseUser.createdAt,
            lastActive: firebaseUser.lastActive,
            isPremium: isPremium,
            emergencyContacts: firebaseUser.emergencyContacts ? firebaseUser.emergencyContacts.length : 0,
            verified: firebaseUser.verified,
            firebaseUid: firebaseUser.uid,
            isOnline: firebaseUser.isOnline,
            provider: firebaseUser.provider || 'email',
            rating: this.calculateUserRating(firebaseUser)
        };
    }

    /**
     * Calculate user safety score
     */
    calculateSafetyScore(user) {
        let score = 80; // Base score
        
        // Add points for having emergency contacts
        if (user.emergencyContacts && user.emergencyContacts.length > 0) {
            score += Math.min(user.emergencyContacts.length * 5, 15);
        }
        
        // Add points for verification
        if (user.verified) {
            score += 5;
        }
        
        // Add points for complete profile
        if (user.phone && user.phone !== 'No phone provided') score += 2;
        if (user.location && user.location !== 'Philippines') score += 2;
        if (user.avatar && !user.avatar.includes('ui-avatars.com')) score += 1;
        
        return Math.min(Math.floor(score), 100);
    }

    /**
     * Calculate user rating
     */
    calculateUserRating(user) {
        let rating = 3.5; // Base rating
        
        // Add rating based on account age
        if (user.createdAt) {
            const accountAge = (new Date() - user.createdAt) / (1000 * 60 * 60 * 24); // days
            if (accountAge > 30) rating += 0.3;
            if (accountAge > 90) rating += 0.2;
        }
        
        // Add rating for verification
        if (user.verified) rating += 0.5;
        
        // Add rating for emergency contacts
        if (user.emergencyContacts && user.emergencyContacts.length >= 2) rating += 0.3;
        
        return Math.min(rating, 5.0).toFixed(1);
    }

    /**
     * Create sample users when no Firebase data is available
     */
    createSampleUsers() {
        return [
            {
                id: 'sample_001',
                name: 'Sample User',
                email: 'sample@qride.com',
                phone: '+63 917 123 4567',
                avatar: 'https://ui-avatars.com/api/?name=Sample+User&background=1E40AF&color=fff&size=80',
                status: 'online',
                location: 'Philippines',
                safetyScore: 95,
                joinDate: new Date(Date.now() - 30 * 24 * 60 * 60 * 1000),
                lastActive: new Date(),
                isPremium: false,
                emergencyContacts: 1,
                verified: true,
                firebaseUid: 'sample_001',
                isOnline: true,
                provider: 'demo',
                rating: 4.5
            }
        ];
    }

    /**
     * Setup Firebase real-time listeners
     */
    setupFirebaseListeners() {
        if (!window.FirebaseConfig) return;
        
        // Listen for user updates
        const userListener = window.FirebaseConfig.listenToUsers((users) => {
            console.log('👥 Received real-time user updates');
            this.loadUsersFromFirebase().then(() => {
                this.filterUsers();
                this.renderUserTable();
                this.renderPagination();
            });
        });

        if (userListener) {
            this.firebaseListeners.push(userListener);
        }
    }

    /**
     * Setup UI event listeners
     */
    setupEventListeners() {
        // Search functionality
        const searchInput = document.getElementById('userSearch');
        if (searchInput) {
            searchInput.addEventListener('input', (e) => {
                this.currentSearch = e.target.value;
                this.currentPage = 1;
                this.filterUsers();
                this.renderUserTable();
                this.renderPagination();
            });
        }

        // Filter functionality
        const filterSelect = document.getElementById('userFilter');
        if (filterSelect) {
            filterSelect.addEventListener('change', (e) => {
                this.currentFilter = e.target.value;
                this.currentPage = 1;
                this.filterUsers();
                this.renderUserTable();
                this.renderPagination();
            });
        }

        // Export functionality
        const exportBtn = document.getElementById('exportUsers');
        if (exportBtn) {
            exportBtn.addEventListener('click', () => {
                this.exportUsers();
            });
        }

        // Auto-refresh toggle
        const autoRefreshToggle = document.getElementById('autoRefresh');
        if (autoRefreshToggle) {
            autoRefreshToggle.addEventListener('change', (e) => {
                this.toggleAutoRefresh(e.target.checked);
            });
        }

        // Pagination
        this.setupPaginationListeners();
    }

    /**
     * Filter users based on search and filter criteria
     */
    filterUsers() {
        let filtered = [...this.users];

        // Apply search filter
        if (this.currentSearch) {
            const query = this.currentSearch.toLowerCase();
            filtered = filtered.filter(user =>
                user.name.toLowerCase().includes(query) ||
                user.email.toLowerCase().includes(query) ||
                user.phone.includes(query) ||
                user.location.toLowerCase().includes(query)
            );
        }

        // Apply type filter
        const now = new Date();
        const sevenDaysAgo = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
        const thirtyDaysAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);

        switch (this.currentFilter) {
            case 'active':
                filtered = filtered.filter(user => 
                    (user.lastActive && user.lastActive > sevenDaysAgo) || user.isOnline
                );
                break;
            case 'premium':
                filtered = filtered.filter(user => user.isPremium);
                break;
            case 'new':
                filtered = filtered.filter(user => 
                    user.createdAt && user.createdAt > thirtyDaysAgo
                );
                break;
            case 'verified':
                filtered = filtered.filter(user => user.verified);
                break;
        }

        this.filteredUsers = filtered;
        this.updateFilterStats();
    }

    /**
     * Render user table with enhanced UI
     */
    renderUserTable() {
        const tableBody = document.getElementById('usersTableBody');
        if (!tableBody) return;

        const startIndex = (this.currentPage - 1) * this.usersPerPage;
        const endIndex = startIndex + this.usersPerPage;
        const pageUsers = this.filteredUsers.slice(startIndex, endIndex);

        if (pageUsers.length === 0) {
            tableBody.innerHTML = `
                <tr>
                    <td colspan="6" class="text-center" style="padding: 3rem;">
                        <div class="no-users-found">
                            <i class="fas fa-users fa-3x" style="color: #94A3B8; margin-bottom: 1rem;"></i>
                            <h3 style="color: #64748B; margin-bottom: 0.5rem;">No Users Found</h3>
                            <p style="color: #94A3B8;">Try adjusting your search or filter criteria.</p>
                        </div>
                    </td>
                </tr>
            `;
            return;
        }

        tableBody.innerHTML = pageUsers.map(user => `
            <tr class="user-row" data-user-id="${user.id}">
                <td class="checkbox-col">
                    <label class="checkbox-container">
                        <input type="checkbox" value="${user.id}">
                        <span class="checkmark"></span>
                    </label>
                </td>
                <td class="user-col">
                    <div class="user-profile">
                        <img src="${user.avatar}" alt="${user.name}" class="user-avatar" 
                             onerror="this.src='https://ui-avatars.com/api/?name=${encodeURIComponent(user.name)}&background=1E40AF&color=fff&size=80'">
                        <div class="user-info">
                            <div class="user-name">${user.name}</div>
                            <div class="user-email">${user.email}</div>
                            <div class="user-phone">${user.phone}</div>
                            ${user.isPremium ? '<span class="user-badge premium"><i class="fas fa-crown"></i> Premium</span>' : ''}
                            ${user.verified ? '<span class="user-badge verified"><i class="fas fa-check-circle"></i> Verified</span>' : ''}
                            ${!user.profileComplete ? '<span class="user-badge incomplete"><i class="fas fa-exclamation-triangle"></i> Incomplete</span>' : ''}
                        </div>
                    </div>
                </td>
                <td class="status-col">
                    <div class="status-indicator ${user.status}">
                        <div class="status-dot"></div>
                        <span>${user.status.charAt(0).toUpperCase() + user.status.slice(1)}</span>
                    </div>
                    <div class="status-meta">
                        <small>${this.getLastActiveText(user.lastActive)}</small>
                    </div>
                </td>
                <td class="safety-col">
                    <div class="safety-score-badge ${this.getSafetyScoreClass(user.safetyScore)}">
                        <i class="fas fa-shield-alt"></i>
                        <span>${user.safetyScore}%</span>
                    </div>
                    <div class="safety-details">
                        <small>${user.emergencyContactCount} contacts • ${user.totalActivities} activities</small>
                    </div>
                    <div class="user-rating">
                        <i class="fas fa-star"></i>
                        <span>${user.rating}</span>
                    </div>
                </td>
                <td class="location-col">
                    <div class="location-badge">
                        <i class="fas fa-map-marker-alt"></i>
                        <span>${user.location}</span>
                    </div>
                    <div class="activity-summary">
                        <small>Last: ${user.lastActivityType}</small>
                    </div>
                </td>
                <td class="actions-col">
                    <div class="action-buttons">
                        <button class="action-btn" onclick="window.UserManagement.showUserDetails('${user.id}')" title="View Details">
                            <i class="fas fa-eye"></i>
                        </button>
                        <button class="action-btn" onclick="window.UserManagement.editUser('${user.id}')" title="Edit User">
                            <i class="fas fa-edit"></i>
                        </button>
                        <button class="action-btn" onclick="window.UserManagement.messageUser('${user.id}')" title="Send Message">
                            <i class="fas fa-comment"></i>
                        </button>
                        <button class="action-btn danger" onclick="window.UserManagement.confirmDeleteUser('${user.id}')" title="Delete User">
                            <i class="fas fa-trash"></i>
                        </button>
                    </div>
                </td>
            </tr>
        `).join('');

        this.updateFilterStats();
    }


    /**
     * Get safety score CSS class
     */
    getSafetyScoreClass(score) {
        if (score >= 90) return 'high';
        if (score >= 70) return 'medium';
        return 'low';
    }

    /**
     * Get last active text
     */
    getLastActiveText(lastActive) {
        if (!lastActive) return 'Never';
        
        const now = new Date();
        const diff = now - new Date(lastActive);
        const minutes = Math.floor(diff / (1000 * 60));
        const hours = Math.floor(diff / (1000 * 60 * 60));
        const days = Math.floor(diff / (1000 * 60 * 60 * 24));
        
        if (minutes < 1) return 'Just now';
        if (minutes < 60) return `${minutes}m ago`;
        if (hours < 24) return `${hours}h ago`;
        if (days < 7) return `${days}d ago`;
        return new Date(lastActive).toLocaleDateString();
    }

    /**
     * Update filter statistics
     */
    updateFilterStats() {
        const showingUsersEl = document.getElementById('showingUsers');
        const totalUsersCountEl = document.getElementById('totalUsersCount');
        const paginationInfoEl = document.getElementById('paginationInfo');

        const startIndex = (this.currentPage - 1) * this.usersPerPage + 1;
        const endIndex = Math.min(this.currentPage * this.usersPerPage, this.filteredUsers.length);

        if (showingUsersEl) {
            showingUsersEl.textContent = `${startIndex}-${endIndex}`;
        }

        if (totalUsersCountEl) {
            totalUsersCountEl.textContent = this.filteredUsers.length.toLocaleString();
        }

        if (paginationInfoEl) {
            paginationInfoEl.textContent = `${startIndex}-${endIndex} of ${this.filteredUsers.length.toLocaleString()}`;
        }
    }

    /**
     * Setup pagination listeners
     */
    setupPaginationListeners() {
        const prevBtn = document.getElementById('prevPage');
        const nextBtn = document.getElementById('nextPage');

        if (prevBtn) {
            prevBtn.addEventListener('click', () => {
                if (this.currentPage > 1) {
                    this.currentPage--;
                    this.renderUserTable();
                    this.renderPagination();
                }
            });
        }

        if (nextBtn) {
            nextBtn.addEventListener('click', () => {
                const totalPages = Math.ceil(this.filteredUsers.length / this.usersPerPage);
                if (this.currentPage < totalPages) {
                    this.currentPage++;
                    this.renderUserTable();
                    this.renderPagination();
                }
            });
        }
    }

    /**
     * Render pagination
     */
    renderPagination() {
        const totalPages = Math.ceil(this.filteredUsers.length / this.usersPerPage);
        const pageNumbersContainer = document.getElementById('pageNumbers');
        
        if (!pageNumbersContainer) return;

        // Update prev/next button states
        const prevBtn = document.getElementById('prevPage');
        const nextBtn = document.getElementById('nextPage');
        
        if (prevBtn) {
            prevBtn.disabled = this.currentPage <= 1;
        }
        
        if (nextBtn) {
            nextBtn.disabled = this.currentPage >= totalPages;
        }

        // Generate page numbers
        const maxVisiblePages = 5;
        const startPage = Math.max(1, this.currentPage - Math.floor(maxVisiblePages / 2));
        const endPage = Math.min(totalPages, startPage + maxVisiblePages - 1);

        let pageNumbersHTML = '';
        
        for (let i = startPage; i <= endPage; i++) {
            pageNumbersHTML += `
                <button class="page-number ${i === this.currentPage ? 'active' : ''}" 
                        onclick="window.UserManagement.goToPage(${i})">
                    ${i}
                </button>
            `;
        }

        pageNumbersContainer.innerHTML = pageNumbersHTML;
    }

    /**
     * Go to specific page
     */
    goToPage(page) {
        const totalPages = Math.ceil(this.filteredUsers.length / this.usersPerPage);
        if (page >= 1 && page <= totalPages) {
            this.currentPage = page;
            this.renderUserTable();
            this.renderPagination();
        }
    }

    /**
     * Show detailed user information modal
     */
    showUserDetails(userId) {
        const user = this.users.find(u => u.id === userId);
        if (!user) return;

        const modal = document.createElement('div');
        modal.className = 'user-details-modal';
        modal.innerHTML = `
            <div class="modal-backdrop" onclick="this.parentElement.remove()"></div>
            <div class="modal-content">
                <div class="modal-header">
                    <h3><i class="fas fa-user"></i> User Profile - ${user.name}</h3>
                    <button class="close-btn" onclick="this.closest('.user-details-modal').remove()">
                        <i class="fas fa-times"></i>
                    </button>
                </div>
                <div class="modal-body">
                    ${this.generateUserProfileHTML(user)}
                </div>
                <div class="modal-footer">
                    <button class="btn-secondary" onclick="this.closest('.user-details-modal').remove()">
                        <i class="fas fa-times"></i> Close
                    </button>
                    <button class="btn-primary" onclick="window.UserManagement.messageUser('${user.id}')">
                        <i class="fas fa-comment"></i> Send Message
                    </button>
                    <button class="btn-warning" onclick="window.UserManagement.editUser('${user.id}')">
                        <i class="fas fa-edit"></i> Edit Profile
                    </button>
                </div>
            </div>
        `;

        document.body.appendChild(modal);
        
        // Animate in
        setTimeout(() => {
            modal.style.opacity = '1';
            modal.querySelector('.modal-content').style.transform = 'translateY(0) scale(1)';
        }, 10);
    }

    /**
     * Generate comprehensive user profile HTML
     */
    generateUserProfileHTML(user) {
        return `
            <div class="user-profile-details">
                <!-- Profile Header -->
                <div class="profile-header">
                    <div class="profile-avatar-large">
                        <img src="${user.avatar}" alt="${user.name}"
                             onerror="this.src='https://ui-avatars.com/api/?name=${encodeURIComponent(user.name)}&background=1E40AF&color=fff&size=120'">
                        <div class="status-indicator ${user.status}">
                            <div class="status-dot"></div>
                            ${user.status.charAt(0).toUpperCase() + user.status.slice(1)}
                        </div>
                    </div>
                    <div class="profile-info">
                        <h4>${user.name}</h4>
                        <p><i class="fas fa-envelope"></i> ${user.email}</p>
                        <p><i class="fas fa-phone"></i> ${user.phone}</p>
                        <p><i class="fas fa-map-marker-alt"></i> ${user.location}</p>
                        <p><i class="fas fa-calendar"></i> Joined ${new Date(user.createdAt).toLocaleDateString()}</p>
                        <div class="profile-badges">
                            ${user.isPremium ? '<span class="badge premium"><i class="fas fa-crown"></i> Premium User</span>' : ''}
                            ${user.verified ? '<span class="badge verified"><i class="fas fa-check-circle"></i> Verified</span>' : ''}
                            ${user.profileComplete ? '<span class="badge complete"><i class="fas fa-check"></i> Complete Profile</span>' : '<span class="badge incomplete"><i class="fas fa-exclamation-triangle"></i> Incomplete Profile</span>'}
                        </div>
                    </div>
                </div>
                
                <!-- Stats Grid -->
                <div class="profile-stats">
                    <div class="stat-card">
                        <div class="stat-icon safety">
                            <i class="fas fa-shield-alt"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${user.safetyScore}%</div>
                            <div class="stat-label">Safety Score</div>
                        </div>
                    </div>
                    
                    <div class="stat-card">
                        <div class="stat-icon activities">
                            <i class="fas fa-chart-line"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${user.totalActivities}</div>
                            <div class="stat-label">Total Activities</div>
                        </div>
                    </div>
                    
                    <div class="stat-card">
                        <div class="stat-icon messages">
                            <i class="fas fa-comments"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${user.totalMessages}</div>
                            <div class="stat-label">Messages Sent</div>
                        </div>
                    </div>
                    
                    <div class="stat-card">
                        <div class="stat-icon contacts">
                            <i class="fas fa-users"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${user.emergencyContactCount}</div>
                            <div class="stat-label">Emergency Contacts</div>
                        </div>
                    </div>
                    
                    <div class="stat-card">
                        <div class="stat-icon scans">
                            <i class="fas fa-qrcode"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${user.totalScans}</div>
                            <div class="stat-label">QR Scans</div>
                        </div>
                    </div>
                    
                    <div class="stat-card">
                        <div class="stat-icon rating">
                            <i class="fas fa-star"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${user.rating}</div>
                            <div class="stat-label">Rating</div>
                        </div>
                    </div>
                </div>
                
                <!-- Recent Activities -->
                ${this.generateActivityTimeline(user.activities)}
                
                <!-- Emergency Contacts -->
                ${this.generateEmergencyContactsList(user.emergencyContacts)}
            </div>
        `;
    }

    /**
     * Generate activity timeline
     */
    generateActivityTimeline(activities) {
        if (!activities || activities.length === 0) {
            return `
                <div class="profile-section">
                    <h5><i class="fas fa-clock"></i> Recent Activity</h5>
                    <div class="no-activity">
                        <i class="fas fa-info-circle"></i>
                        <span>No recent activity found</span>
                    </div>
                </div>
            `;
        }

        const recentActivities = activities.slice(0, 5);
        
        return `
            <div class="profile-section">
                <h5><i class="fas fa-clock"></i> Recent Activity</h5>
                <div class="activity-timeline">
                    ${recentActivities.map(activity => `
                        <div class="timeline-item">
                            <div class="timeline-icon ${activity.type}">
                                <i class="fas fa-${this.getActivityIcon(activity.type)}"></i>
                            </div>
                            <div class="timeline-content">
                                <div class="timeline-title">${activity.title}</div>
                                <div class="timeline-description">${activity.description}</div>
                                <div class="timeline-time">${this.getTimeAgo(activity.timestamp)}</div>
                                ${activity.location ? `<div class="timeline-location"><i class="fas fa-map-marker-alt"></i> ${activity.location}</div>` : ''}
                            </div>
                        </div>
                    `).join('')}
                </div>
            </div>
        `;
    }

    /**
     * Generate emergency contacts list
     */
    generateEmergencyContactsList(emergencyContacts) {
        if (!emergencyContacts || emergencyContacts.length === 0) {
            return `
                <div class="profile-section">
                    <h5><i class="fas fa-phone"></i> Emergency Contacts</h5>
                    <div class="no-contacts">
                        <i class="fas fa-info-circle"></i>
                        <span>No emergency contacts configured</span>
                    </div>
                </div>
            `;
        }

        return `
            <div class="profile-section">
                <h5><i class="fas fa-phone"></i> Emergency Contacts</h5>
                <div class="contacts-grid">
                    ${emergencyContacts.map((contact, index) => `
                        <div class="contact-card">
                            <div class="contact-icon">
                                <i class="fas fa-user"></i>
                            </div>
                            <div class="contact-info">
                                <div class="contact-name">${typeof contact === 'string' ? `Contact ${index + 1}` : contact.name || `Contact ${index + 1}`}</div>
                                <div class="contact-phone">${typeof contact === 'string' ? contact : contact.phone || contact}</div>
                                <div class="contact-relationship">${typeof contact === 'string' ? 'Emergency Contact' : contact.relationship || 'Emergency Contact'}</div>
                            </div>
                            ${index === 0 ? '<div class="primary-badge"><i class="fas fa-star"></i> Primary</div>' : ''}
                        </div>
                    `).join('')}
                </div>
            </div>
        `;
    }

    /**
     * Get activity icon
     */
    getActivityIcon(type) {
        const icons = {
            ride: 'car',
            scan: 'qrcode',
            emergency: 'exclamation-triangle',
            message: 'comment',
            social: 'users',
            system: 'cog'
        };
        return icons[type] || 'circle';
    }

    /**
     * Get time ago text
     */
    getTimeAgo(timestamp) {
        if (!timestamp) return 'Unknown';
        
        const now = new Date();
        const time = new Date(timestamp);
        const diff = now - time;
        
        const minutes = Math.floor(diff / (1000 * 60));
        const hours = Math.floor(diff / (1000 * 60 * 60));
        const days = Math.floor(diff / (1000 * 60 * 60 * 24));
        
        if (minutes < 1) return 'Just now';
        if (minutes < 60) return `${minutes}m ago`;
        if (hours < 24) return `${hours}h ago`;
        if (days < 7) return `${days}d ago`;
        return time.toLocaleDateString();
    }

    /**
     * Message user
     */
    messageUser(userId) {
        const user = this.users.find(u => u.id === userId);
        if (!user) return;

        // Placeholder for messaging functionality
        alert(`Send message to ${user.name}\nEmail: ${user.email}\nPhone: ${user.phone}`);
    }

    /**
     * Confirm delete user
     */
    confirmDeleteUser(userId) {
        const user = this.users.find(u => u.id === userId);
        if (!user) return;

        if (confirm(`Are you sure you want to delete ${user.name}?\nThis action cannot be undone.`)) {
            this.deleteUser(userId);
        }
    }

    /**
     * Delete user
     */
    async deleteUser(userId) {
        try {
            // In a real implementation, this would delete from Firebase
            console.log(`Would delete user: ${userId}`);
            
            // For now, just remove from local array
            this.users = this.users.filter(u => u.id !== userId);
            this.totalUsers = this.users.length;
            this.filterUsers();
            this.renderUserTable();
            this.renderPagination();
            
            // Show success message
            this.showToast('User deleted successfully', 'success');
        } catch (error) {
            console.error('Error deleting user:', error);
            this.showToast('Failed to delete user', 'error');
        }
    }

    /**
     * Export users to CSV
     */
    async exportUsers() {
        try {
            console.log('📥 Exporting users to CSV...');
            
            if (window.FirebaseConfig) {
                await window.FirebaseConfig.exportData('users', 'qride-users');
            } else {
                // Fallback local export
                const csvData = this.generateCSVData();
                this.downloadCSV(csvData, 'qride-users.csv');
            }
            
            this.showToast('Users exported successfully!', 'success');
        } catch (error) {
            console.error('❌ Error exporting users:', error);
            this.showToast('Failed to export users', 'error');
        }
    }

    /**
     * Generate CSV data for local export
     */
    generateCSVData() {
        const headers = ['Name', 'Email', 'Phone', 'Location', 'Status', 'Safety Score', 'Total Activities', 'Emergency Contacts', 'Created At', 'Last Active'];
        const rows = this.filteredUsers.map(user => [
            user.name,
            user.email,
            user.phone,
            user.location,
            user.status,
            user.safetyScore,
            user.totalActivities,
            user.emergencyContactCount,
            new Date(user.createdAt).toLocaleDateString(),
            user.lastActive ? new Date(user.lastActive).toLocaleDateString() : 'Never'
        ]);

        return [headers, ...rows].map(row => 
            row.map(cell => `"${String(cell).replace(/"/g, '""')}"`).join(',')
        ).join('\n');
    }

    /**
     * Download CSV file
     */
    downloadCSV(csvData, filename) {
        const blob = new Blob([csvData], { type: 'text/csv' });
        const url = URL.createObjectURL(blob);
        const link = document.createElement('a');
        link.href = url;
        link.download = filename;
        link.click();
        URL.revokeObjectURL(url);
    }

    /**
     * Toggle auto-refresh
     */
    toggleAutoRefresh(enabled) {
        console.log(`🔄 Auto-refresh: ${enabled ? 'ENABLED' : 'DISABLED'}`);
        // Auto-refresh is handled by Firebase listeners
    }

    /**
     * Edit user (placeholder)
     */
    editUser(userId) {
        console.log(`✏️ Edit user: ${userId}`);
        this.showToast('User editing feature coming soon!', 'info');
    }

    /**
     * Send message to user (placeholder)
     */
    messageUser(userId) {
        const user = this.users.find(u => u.id === userId);
        if (user) {
            console.log(`💬 Message user: ${user.name}`);
            this.showToast(`Message feature for ${user.name} coming soon!`, 'info');
        }
    }

    /**
     * Confirm delete user
     */
    confirmDeleteUser(userId) {
        const user = this.users.find(u => u.id === userId);
        if (user) {
            const confirmed = confirm(`Are you sure you want to delete user "${user.name}"? This action cannot be undone.`);
            if (confirmed) {
                this.deleteUser(userId);
            }
        }
    }

    /**
     * Delete user (placeholder)
     */
    deleteUser(userId) {
        console.log(`🗑️ Delete user: ${userId}`);
        this.showToast('User deletion feature requires additional permissions', 'warning');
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
        
        setTimeout(() => {
            toast.style.opacity = '1';
            toast.style.transform = 'translateY(0)';
        }, 10);
        
        setTimeout(() => {
            toast.style.opacity = '0';
            toast.style.transform = 'translateY(-100%)';
            setTimeout(() => {
                if (document.body.contains(toast)) {
                    document.body.removeChild(toast);
                }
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
     * Cleanup and destroy
     */
    destroy() {
        // Cleanup Firebase listeners
        this.firebaseListeners.forEach(unsubscribe => {
            if (typeof unsubscribe === 'function') {
                unsubscribe();
            }
        });
        this.firebaseListeners = [];

        this.isInitialized = false;
        console.log('🗑️ UserManagement destroyed');
    }
}

// Create global instance
window.UserManagement = new UserManagement();

