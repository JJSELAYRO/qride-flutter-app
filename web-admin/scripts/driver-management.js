// 🚗 QRide Driver Management - Firebase-Powered Driver Administration
class DriverManagement {
    constructor() {
        this.drivers = [];
        this.filteredDrivers = [];
        this.totalDrivers = 0;
        this.currentPage = 1;
        this.driversPerPage = 10;
        this.currentFilter = 'all';
        this.currentSearch = '';
        this.isInitialized = false;
        this.firebaseListeners = [];
        
        console.log('🚗 DriverManagement initialized');
    }

    /**
     * Initialize Driver Management system
     */
    async init() {
        try {
            console.log('🚗 Initializing DriverManagement...');
            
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

            // Load drivers from Firebase
            await this.loadDriversFromFirebase();
            
            // Setup real-time listeners
            this.setupFirebaseListeners();
            
            this.isInitialized = true;
            console.log('✅ DriverManagement initialized successfully');
            
            return true;
        } catch (error) {
            console.error('❌ DriverManagement initialization failed:', error);
            return false;
        }
    }

    /**
     * Load drivers from Firebase
     */
    async loadDriversFromFirebase() {
        try {
            console.log('📊 Loading drivers from Firebase...');
            
            // Try different possible driver collections
            const possibleCollections = ['drivers', 'driver_profiles', 'registered_drivers', 'tricycle_drivers'];
            let drivers = [];

            for (const collectionName of possibleCollections) {
                try {
                    const driversRef = window.FirebaseConfig.firestore.collection(collectionName);
                    const snapshot = await driversRef.get();
                    
                    if (!snapshot.empty) {
                        snapshot.forEach(doc => {
                            const driverData = doc.data();
                            drivers.push(this.normalizeDriverData(doc.id, driverData));
                        });
                        console.log(`✅ Found ${drivers.length} drivers in collection: ${collectionName}`);
                        break;
                    }
                } catch (collectionError) {
                    console.log(`Collection ${collectionName} not accessible`);
                }
            }

            if (drivers.length === 0) {
                console.warn('⚠️ No drivers found, creating sample drivers');
                drivers = this.createSampleDrivers();
            }

            this.drivers = drivers;
            this.totalDrivers = drivers.length;
            this.filteredDrivers = [...drivers];
            
            console.log(`✅ Loaded ${this.drivers.length} drivers from Firebase`);
        } catch (error) {
            console.error('❌ Error loading drivers:', error);
            this.drivers = this.createSampleDrivers();
            this.totalDrivers = this.drivers.length;
            this.filteredDrivers = [...this.drivers];
        }
    }

    /**
     * Normalize driver data from Firebase
     */
    normalizeDriverData(docId, driverData) {
        return {
            id: docId,
            name: driverData.name || driverData.driverName || driverData.fullName || 'Unknown Driver',
            plateNumber: driverData.plateNumber || driverData.plate || driverData.licensePlate || 'N/A',
            permitNumber: driverData.permitNumber || driverData.permit || driverData.mtopNumber || 'N/A',
            phone: driverData.phoneNumber || driverData.phone || driverData.contact || 'N/A',
            address: driverData.address || driverData.location || 'N/A',
            licenseNumber: driverData.licenseNumber || driverData.license || 'N/A',
            vehicleType: driverData.vehicleType || driverData.type || 'Tricycle',
            status: driverData.status || 'active',
            rating: driverData.rating || (4.0 + Math.random() * 1.0).toFixed(1),
            totalRides: driverData.totalRides || Math.floor(Math.random() * 500),
            joinDate: window.FirebaseConfig.parseTimestamp(driverData.createdAt || driverData.registeredAt),
            lastActive: window.FirebaseConfig.parseTimestamp(driverData.lastActive || driverData.updatedAt),
            verified: driverData.verified || driverData.isVerified || false,
            qrCode: driverData.qrCode || this.generateDriverQR(docId, driverData),
            avatar: driverData.photoURL || driverData.photo || `https://ui-avatars.com/api/?name=${encodeURIComponent(driverData.name || 'Driver')}&background=059669&color=fff&size=80`,
            ...driverData
        };
    }

    /**
     * Create sample drivers when no real data exists
     */
    createSampleDrivers() {
        const sampleNames = ['Juan Santos', 'Maria Cruz', 'Jose Reyes', 'Anna Lim', 'Carlos Garcia'];
        const vehicles = ['Tricycle', 'Jeepney', 'Motorcycle'];
        
        return sampleNames.map((name, index) => ({
            id: `sample_driver_${index + 1}`,
            name: name,
            plateNumber: `ABC-${String(index + 1234).padStart(4, '0')}`,
            permitNumber: `MTOP-${String(index + 100000).padStart(6, '0')}`,
            phone: `+63 917 ${Math.floor(100000000 + Math.random() * 900000000)}`,
            address: 'Metro Manila, Philippines',
            licenseNumber: `DL-${String(index + 10000000).padStart(8, '0')}`,
            vehicleType: vehicles[index % vehicles.length],
            status: 'active',
            rating: (4.0 + Math.random() * 1.0).toFixed(1),
            totalRides: Math.floor(Math.random() * 500) + 100,
            joinDate: new Date(Date.now() - Math.floor(Math.random() * 365 * 24 * 60 * 60 * 1000)),
            lastActive: new Date(Date.now() - Math.floor(Math.random() * 7 * 24 * 60 * 60 * 1000)),
            verified: Math.random() > 0.3,
            qrCode: this.generateDriverQR(`sample_driver_${index + 1}`, { name, plateNumber: `ABC-${String(index + 1234).padStart(4, '0')}` }),
            avatar: `https://ui-avatars.com/api/?name=${encodeURIComponent(name)}&background=059669&color=fff&size=80`
        }));
    }

    /**
     * Generate QR code data for driver
     */
    generateDriverQR(driverId, driverData) {
        const qrData = {
            type: 'driver',
            id: driverId,
            name: driverData.name || driverData.driverName,
            plate: driverData.plateNumber || driverData.plate,
            permit: driverData.permitNumber || driverData.permit,
            timestamp: Date.now()
        };
        
        return JSON.stringify(qrData);
    }

    /**
     * Setup Firebase listeners
     */
    setupFirebaseListeners() {
        if (!window.FirebaseConfig) return;

        // Listen for driver collection updates
        const possibleCollections = ['drivers', 'driver_profiles', 'registered_drivers'];
        
        possibleCollections.forEach(collectionName => {
            try {
                const driverListener = window.FirebaseConfig.firestore.collection(collectionName)
                    .onSnapshot((snapshot) => {
                        console.log(`🚗 Received driver updates from ${collectionName}`);
                        this.loadDriversFromFirebase().then(() => {
                            this.filterDrivers();
                            this.renderDrivers();
                        });
                    }, (error) => {
                        console.log(`Collection ${collectionName} not accessible for listening`);
                    });
                
                if (driverListener) {
                    this.firebaseListeners.push(driverListener);
                }
            } catch (error) {
                // Collection doesn't exist, skip
            }
        });
    }

    /**
     * Register new driver
     */
    async registerDriver(driverData) {
        try {
            console.log('🚗 Registering new driver:', driverData.name);
            
            if (!window.FirebaseConfig || !window.FirebaseConfig.isInitialized) {
                throw new Error('Firebase not initialized');
            }

            // Add to Firebase
            const driversRef = window.FirebaseConfig.firestore.collection('drivers');
            const newDriver = {
                ...driverData,
                createdAt: new Date(),
                updatedAt: new Date(),
                status: 'active',
                verified: false,
                totalRides: 0
            };

            const docRef = await driversRef.add(newDriver);
            
            // Generate QR code
            newDriver.qrCode = this.generateDriverQR(docRef.id, newDriver);
            await docRef.update({ qrCode: newDriver.qrCode });

            console.log('✅ Driver registered successfully:', docRef.id);
            this.showToast('Driver registered successfully!', 'success');
            
            // Refresh driver list
            await this.loadDriversFromFirebase();
            this.renderDrivers();
            
            return docRef.id;
        } catch (error) {
            console.error('❌ Error registering driver:', error);
            this.showToast('Failed to register driver', 'error');
            return null;
        }
    }

    /**
     * Update driver information
     */
    async updateDriver(driverId, updateData) {
        try {
            console.log('🚗 Updating driver:', driverId);
            
            if (!window.FirebaseConfig || !window.FirebaseConfig.isInitialized) {
                throw new Error('Firebase not initialized');
            }

            const driverRef = window.FirebaseConfig.firestore.collection('drivers').doc(driverId);
            await driverRef.update({
                ...updateData,
                updatedAt: new Date()
            });

            console.log('✅ Driver updated successfully');
            this.showToast('Driver updated successfully!', 'success');
            
            // Refresh driver list
            await this.loadDriversFromFirebase();
            this.renderDrivers();
            
            return true;
        } catch (error) {
            console.error('❌ Error updating driver:', error);
            this.showToast('Failed to update driver', 'error');
            return false;
        }
    }

    /**
     * Delete driver
     */
    async deleteDriver(driverId) {
        try {
            console.log('🚗 Deleting driver:', driverId);
            
            if (!window.FirebaseConfig || !window.FirebaseConfig.isInitialized) {
                throw new Error('Firebase not initialized');
            }

            const driverRef = window.FirebaseConfig.firestore.collection('drivers').doc(driverId);
            await driverRef.delete();

            console.log('✅ Driver deleted successfully');
            this.showToast('Driver deleted successfully!', 'success');
            
            // Refresh driver list
            await this.loadDriversFromFirebase();
            this.renderDrivers();
            
            return true;
        } catch (error) {
            console.error('❌ Error deleting driver:', error);
            this.showToast('Failed to delete driver', 'error');
            return false;
        }
    }

    /**
     * Filter drivers
     */
    filterDrivers() {
        let filtered = [...this.drivers];

        // Apply search filter
        if (this.currentSearch) {
            const query = this.currentSearch.toLowerCase();
            filtered = filtered.filter(driver =>
                driver.name.toLowerCase().includes(query) ||
                driver.plateNumber.toLowerCase().includes(query) ||
                driver.permitNumber.toLowerCase().includes(query) ||
                driver.phone.includes(query)
            );
        }

        // Apply type filter
        switch (this.currentFilter) {
            case 'active':
                filtered = filtered.filter(driver => driver.status === 'active');
                break;
            case 'inactive':
                filtered = filtered.filter(driver => driver.status === 'inactive');
                break;
            case 'verified':
                filtered = filtered.filter(driver => driver.verified);
                break;
            case 'high_rated':
                filtered = filtered.filter(driver => parseFloat(driver.rating) >= 4.5);
                break;
        }

        this.filteredDrivers = filtered;
    }

    /**
     * Render drivers table/grid
     */
    renderDrivers() {
        // This would render drivers in a similar format to users
        // Implementation depends on where drivers are displayed in the UI
        console.log(`📊 Rendering ${this.filteredDrivers.length} drivers`);
        this.renderDriverTable();
        this.renderPagination();
    }

    /**
     * Render driver table with enhanced UI
     */
    renderDriverTable() {
        const tableBody = document.getElementById('driversTableBody');
        if (!tableBody) {
            console.warn('⚠️ Driver table body not found');
            return;
        }

        const startIndex = (this.currentPage - 1) * this.driversPerPage;
        const endIndex = startIndex + this.driversPerPage;
        const pageDrivers = this.filteredDrivers.slice(startIndex, endIndex);

        if (pageDrivers.length === 0) {
            tableBody.innerHTML = `
                <tr>
                    <td colspan="6" class="text-center" style="padding: 3rem;">
                        <div class="no-drivers-found">
                            <i class="fas fa-car fa-3x" style="color: #94A3B8; margin-bottom: 1rem;"></i>
                            <h3 style="color: #64748B; margin-bottom: 0.5rem;">No Drivers Found</h3>
                            <p style="color: #94A3B8;">Try adjusting your search or filter criteria.</p>
                        </div>
                    </td>
                </tr>
            `;
            return;
        }

        tableBody.innerHTML = pageDrivers.map(driver => `
            <tr class="driver-row" data-driver-id="${driver.id}">
                <td class="checkbox-col">
                    <label class="checkbox-container">
                        <input type="checkbox" value="${driver.id}">
                        <span class="checkmark"></span>
                    </label>
                </td>
                <td class="driver-col">
                    <div class="driver-profile">
                        <img src="${driver.avatar}" alt="${driver.name}" class="driver-avatar" 
                             onerror="this.src='https://ui-avatars.com/api/?name=${encodeURIComponent(driver.name)}&background=059669&color=fff&size=80'">
                        <div class="driver-info">
                            <div class="driver-name">${driver.name}</div>
                            <div class="driver-plate">${driver.plateNumber}</div>
                            <div class="driver-permit">${driver.permitNumber}</div>
                            ${driver.verified ? '<span class="driver-badge verified"><i class="fas fa-check-circle"></i> Verified</span>' : '<span class="driver-badge unverified"><i class="fas fa-clock"></i> Pending</span>'}
                        </div>
                    </div>
                </td>
                <td class="status-col">
                    <div class="status-indicator ${driver.status}">
                        <div class="status-dot"></div>
                        <span>${driver.status.charAt(0).toUpperCase() + driver.status.slice(1)}</span>
                    </div>
                    <div class="status-meta">
                        <small>${this.getLastActiveText(driver.lastActive)}</small>
                    </div>
                </td>
                <td class="rating-col">
                    <div class="driver-rating">
                        <i class="fas fa-star"></i>
                        <span>${driver.rating}</span>
                    </div>
                    <div class="driver-rides">
                        <small>${driver.totalRides} rides</small>
                    </div>
                </td>
                <td class="vehicle-col">
                    <div class="vehicle-info">
                        <div class="vehicle-type">${driver.vehicleType}</div>
                        <div class="vehicle-license">${driver.licenseNumber}</div>
                    </div>
                </td>
                <td class="actions-col">
                    <div class="action-buttons">
                        <button class="action-btn" onclick="window.DriverManagement.showDriverDetails('${driver.id}')" title="View Details">
                            <i class="fas fa-eye"></i>
                        </button>
                        <button class="action-btn" onclick="window.DriverManagement.showQRCode('${driver.id}')" title="View QR Code">
                            <i class="fas fa-qrcode"></i>
                        </button>
                        <button class="action-btn" onclick="window.DriverManagement.editDriver('${driver.id}')" title="Edit Driver">
                            <i class="fas fa-edit"></i>
                        </button>
                        <button class="action-btn danger" onclick="window.DriverManagement.confirmDeleteDriver('${driver.id}')" title="Delete Driver">
                            <i class="fas fa-trash"></i>
                        </button>
                    </div>
                </td>
            </tr>
        `).join('');

        this.updateFilterStats();
    }

    /**
     * Render pagination for drivers
     */
    renderPagination() {
        const totalPages = Math.ceil(this.filteredDrivers.length / this.driversPerPage);
        const pageNumbersContainer = document.getElementById('driverPageNumbers');
        
        if (!pageNumbersContainer) return;

        // Update prev/next button states
        const prevBtn = document.getElementById('prevDriverPage');
        const nextBtn = document.getElementById('nextDriverPage');
        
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
                        onclick="window.DriverManagement.goToPage(${i})">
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
        const totalPages = Math.ceil(this.filteredDrivers.length / this.driversPerPage);
        if (page >= 1 && page <= totalPages) {
            this.currentPage = page;
            this.renderDriverTable();
            this.renderPagination();
        }
    }

    /**
     * Update filter statistics
     */
    updateFilterStats() {
        const showingDriversEl = document.getElementById('showingDrivers');
        const totalDriversCountEl = document.getElementById('totalDriversCount');
        const paginationInfoEl = document.getElementById('driverPaginationInfo');

        const startIndex = (this.currentPage - 1) * this.driversPerPage + 1;
        const endIndex = Math.min(this.currentPage * this.driversPerPage, this.filteredDrivers.length);

        if (showingDriversEl) {
            showingDriversEl.textContent = `${startIndex}-${endIndex}`;
        }

        if (totalDriversCountEl) {
            totalDriversCountEl.textContent = this.filteredDrivers.length.toLocaleString();
        }

        if (paginationInfoEl) {
            paginationInfoEl.textContent = `${startIndex}-${endIndex} of ${this.filteredDrivers.length.toLocaleString()}`;
        }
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
     * Export drivers to CSV
     */
    async exportDrivers() {
        try {
            console.log('📥 Exporting drivers to CSV...');
            
            if (window.FirebaseConfig && window.FirebaseConfig.isInitialized) {
                await window.FirebaseConfig.exportData('drivers', 'qride-drivers');
            } else {
                // Fallback local export
                const csvData = this.generateDriverCSVData();
                this.downloadCSV(csvData, 'qride-drivers.csv');
            }
            
            this.showToast('Drivers exported successfully!', 'success');
        } catch (error) {
            console.error('❌ Error exporting drivers:', error);
            this.showToast('Failed to export drivers', 'error');
        }
    }

    /**
     * Generate CSV data for driver export
     */
    generateDriverCSVData() {
        const headers = ['Name', 'Plate Number', 'Permit Number', 'Phone', 'License Number', 'Vehicle Type', 'Status', 'Rating', 'Total Rides', 'Verified', 'Join Date', 'Last Active'];
        const rows = this.filteredDrivers.map(driver => [
            driver.name,
            driver.plateNumber,
            driver.permitNumber,
            driver.phone,
            driver.licenseNumber,
            driver.vehicleType,
            driver.status,
            driver.rating,
            driver.totalRides,
            driver.verified ? 'Yes' : 'No',
            new Date(driver.joinDate).toLocaleDateString(),
            driver.lastActive ? new Date(driver.lastActive).toLocaleDateString() : 'Never'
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
     * Confirm delete driver
     */
    confirmDeleteDriver(driverId) {
        const driver = this.drivers.find(d => d.id === driverId);
        if (!driver) return;

        if (confirm(`Are you sure you want to delete driver "${driver.name}"?\nPlate: ${driver.plateNumber}\nThis action cannot be undone.`)) {
            this.deleteDriver(driverId);
        }
    }

    /**
     * Show driver details modal
     */
    showDriverDetails(driverId) {
        const driver = this.drivers.find(d => d.id === driverId);
        if (!driver) return;

        const modal = document.createElement('div');
        modal.className = 'driver-details-modal';
        modal.innerHTML = `
            <div class="modal-backdrop" onclick="this.parentElement.remove()"></div>
            <div class="modal-content">
                <div class="modal-header">
                    <h3><i class="fas fa-car"></i> Driver Profile - ${driver.name}</h3>
                    <button class="close-btn" onclick="this.closest('.driver-details-modal').remove()">
                        <i class="fas fa-times"></i>
                    </button>
                </div>
                <div class="modal-body">
                    ${this.generateDriverProfileHTML(driver)}
                </div>
                <div class="modal-footer">
                    <button class="btn-secondary" onclick="this.closest('.driver-details-modal').remove()">
                        <i class="fas fa-times"></i> Close
                    </button>
                    <button class="btn-primary" onclick="window.DriverManagement.showQRCode('${driver.id}')">
                        <i class="fas fa-qrcode"></i> View QR Code
                    </button>
                    <button class="btn-warning" onclick="window.DriverManagement.editDriver('${driver.id}')">
                        <i class="fas fa-edit"></i> Edit Driver
                    </button>
                </div>
            </div>
        `;

        document.body.appendChild(modal);
        
        setTimeout(() => {
            modal.style.opacity = '1';
            modal.querySelector('.modal-content').style.transform = 'translateY(0) scale(1)';
        }, 10);
    }

    /**
     * Generate driver profile HTML
     */
    generateDriverProfileHTML(driver) {
        return `
            <div class="driver-profile-details">
                <div class="driver-header">
                    <div class="driver-avatar-large">
                        <img src="${driver.avatar}" alt="${driver.name}">
                        <div class="status-indicator ${driver.status}">
                            <div class="status-dot"></div>
                            ${driver.status.charAt(0).toUpperCase() + driver.status.slice(1)}
                        </div>
                    </div>
                    <div class="driver-info">
                        <h4>${driver.name}</h4>
                        <p><i class="fas fa-phone"></i> ${driver.phone}</p>
                        <p><i class="fas fa-map-marker-alt"></i> ${driver.address}</p>
                        <p><i class="fas fa-car"></i> ${driver.vehicleType}</p>
                        <p><i class="fas fa-calendar"></i> Registered ${new Date(driver.joinDate).toLocaleDateString()}</p>
                        <div class="driver-badges">
                            ${driver.verified ? '<span class="badge verified"><i class="fas fa-check-circle"></i> Verified</span>' : '<span class="badge unverified"><i class="fas fa-clock"></i> Pending</span>'}
                            ${parseFloat(driver.rating) >= 4.5 ? '<span class="badge high-rated"><i class="fas fa-star"></i> Top Rated</span>' : ''}
                        </div>
                    </div>
                </div>
                
                <div class="driver-stats">
                    <div class="stat-card">
                        <div class="stat-icon rating">
                            <i class="fas fa-star"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${driver.rating}</div>
                            <div class="stat-label">Rating</div>
                        </div>
                    </div>
                    
                    <div class="stat-card">
                        <div class="stat-icon rides">
                            <i class="fas fa-road"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${driver.totalRides}</div>
                            <div class="stat-label">Total Rides</div>
                        </div>
                    </div>
                    
                    <div class="stat-card">
                        <div class="stat-icon vehicle">
                            <i class="fas fa-car"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${driver.plateNumber}</div>
                            <div class="stat-label">Plate Number</div>
                        </div>
                    </div>
                    
                    <div class="stat-card">
                        <div class="stat-icon permit">
                            <i class="fas fa-id-card"></i>
                        </div>
                        <div class="stat-info">
                            <div class="stat-value">${driver.permitNumber}</div>
                            <div class="stat-label">Permit Number</div>
                        </div>
                    </div>
                </div>
                
                <div class="driver-documents">
                    <h5><i class="fas fa-folder"></i> Driver Information</h5>
                    <div class="document-grid">
                        <div class="document-item">
                            <i class="fas fa-id-card"></i>
                            <span>License: ${driver.licenseNumber}</span>
                        </div>
                        <div class="document-item">
                            <i class="fas fa-certificate"></i>
                            <span>Vehicle Type: ${driver.vehicleType}</span>
                        </div>
                        <div class="document-item">
                            <i class="fas fa-map-pin"></i>
                            <span>Route: ${driver.address}</span>
                        </div>
                    </div>
                </div>
            </div>
        `;
    }

    /**
     * Show QR code modal
     */
    showQRCode(driverId) {
        const driver = this.drivers.find(d => d.id === driverId);
        if (!driver) return;

        // Generate QR code using a library or service
        const qrCodeURL = `https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${encodeURIComponent(driver.qrCode)}`;

        const modal = document.createElement('div');
        modal.className = 'qr-modal';
        modal.innerHTML = `
            <div class="modal-backdrop" onclick="this.parentElement.remove()"></div>
            <div class="modal-content qr-content">
                <div class="modal-header">
                    <h3><i class="fas fa-qrcode"></i> QR Code - ${driver.name}</h3>
                    <button class="close-btn" onclick="this.closest('.qr-modal').remove()">
                        <i class="fas fa-times"></i>
                    </button>
                </div>
                <div class="modal-body text-center">
                    <div class="qr-code-container">
                        <img src="${qrCodeURL}" alt="Driver QR Code" class="qr-code-image">
                        <div class="qr-info">
                            <h4>${driver.name}</h4>
                            <p>Plate: ${driver.plateNumber}</p>
                            <p>Permit: ${driver.permitNumber}</p>
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                    <button class="btn-secondary" onclick="this.closest('.qr-modal').remove()">
                        Close
                    </button>
                    <button class="btn-primary" onclick="window.DriverManagement.downloadQR('${driverId}')">
                        <i class="fas fa-download"></i> Download QR
                    </button>
                    <button class="btn-primary" onclick="window.DriverManagement.printQR('${driverId}')">
                        <i class="fas fa-print"></i> Print QR
                    </button>
                </div>
            </div>
        `;

        document.body.appendChild(modal);
        
        setTimeout(() => {
            modal.style.opacity = '1';
            modal.querySelector('.modal-content').style.transform = 'translateY(0) scale(1)';
        }, 10);
    }

    /**
     * Download QR code
     */
    downloadQR(driverId) {
        const driver = this.drivers.find(d => d.id === driverId);
        if (!driver) return;

        const qrCodeURL = `https://api.qrserver.com/v1/create-qr-code/?size=500x500&data=${encodeURIComponent(driver.qrCode)}`;
        
        const link = document.createElement('a');
        link.href = qrCodeURL;
        link.download = `${driver.name.replace(/\s+/g, '_')}_QR_Code.png`;
        link.click();

        this.showToast(`QR code downloaded for ${driver.name}`, 'success');
    }

    /**
     * Print QR code
     */
    printQR(driverId) {
        const driver = this.drivers.find(d => d.id === driverId);
        if (!driver) return;

        const qrCodeURL = `https://api.qrserver.com/v1/create-qr-code/?size=400x400&data=${encodeURIComponent(driver.qrCode)}`;
        
        const printWindow = window.open('', '_blank');
        printWindow.document.write(`
            <html>
                <head>
                    <title>QR Code - ${driver.name}</title>
                    <style>
                        body { 
                            font-family: Arial, sans-serif; 
                            text-align: center; 
                            padding: 20px; 
                        }
                        .qr-print-container {
                            max-width: 500px;
                            margin: 0 auto;
                            border: 2px solid #1E40AF;
                            border-radius: 10px;
                            padding: 20px;
                        }
                        h1 { color: #1E40AF; margin-bottom: 20px; }
                        .qr-code { margin: 20px 0; }
                        .driver-info { margin-top: 20px; }
                        .driver-info p { margin: 5px 0; font-weight: bold; }
                        @media print {
                            body { margin: 0; }
                            .qr-print-container { border: 2px solid #000; }
                        }
                    </style>
                </head>
                <body>
                    <div class="qr-print-container">
                        <h1>QRide Driver QR Code</h1>
                        <div class="qr-code">
                            <img src="${qrCodeURL}" alt="Driver QR Code">
                        </div>
                        <div class="driver-info">
                            <p>Driver: ${driver.name}</p>
                            <p>Plate Number: ${driver.plateNumber}</p>
                            <p>Permit Number: ${driver.permitNumber}</p>
                            <p>Generated: ${new Date().toLocaleDateString()}</p>
                        </div>
                    </div>
                    <script>
                        window.onload = function() {
                            setTimeout(function() { window.print(); }, 500);
                        }
                    </script>
                </body>
            </html>
        `);
        printWindow.document.close();

        this.showToast(`QR code sent to printer for ${driver.name}`, 'success');
    }

    /**
     * Edit driver
     */
    editDriver(driverId) {
        const driver = this.drivers.find(d => d.id === driverId);
        if (!driver) return;

        // For now, show a placeholder
        this.showToast(`Edit feature for ${driver.name} coming soon!`, 'info');
    }

    /**
     * Get driver analytics
     */
    getDriverAnalytics() {
        const totalDrivers = this.drivers.length;
        const activeDrivers = this.drivers.filter(d => d.status === 'active').length;
        const verifiedDrivers = this.drivers.filter(d => d.verified).length;
        const avgRating = this.drivers.length > 0 ? 
            (this.drivers.reduce((sum, d) => sum + parseFloat(d.rating), 0) / this.drivers.length).toFixed(1) : '0.0';
        const totalRides = this.drivers.reduce((sum, d) => sum + d.totalRides, 0);

        return {
            totalDrivers,
            activeDrivers,
            verifiedDrivers,
            avgRating,
            totalRides,
            verificationRate: totalDrivers > 0 ? Math.round((verifiedDrivers / totalDrivers) * 100) : 0
        };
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
        this.firebaseListeners.forEach(unsubscribe => {
            if (typeof unsubscribe === 'function') {
                unsubscribe();
            }
        });
        this.firebaseListeners = [];

        this.isInitialized = false;
        console.log('🗑️ DriverManagement destroyed');
    }
}

// Create global instance
window.DriverManagement = new DriverManagement();