// 🔍 QRide Firebase Debug & Diagnostics Tool
class FirebaseDebugger {
    constructor() {
        this.results = {
            network: null,
            sdk: null,
            config: null,
            permissions: null,
            services: []
        };
    }

    /**
     * Run comprehensive Firebase diagnostics
     */
    async runDiagnostics() {
        console.log('🔍 Starting Firebase diagnostics...');
        
        const tests = [
            { name: 'Network Connectivity', test: () => this.testNetworkConnectivity() },
            { name: 'Firebase SDK Loading', test: () => this.testSDKLoading() },
            { name: 'Firebase Configuration', test: () => this.testConfiguration() },
            { name: 'Firebase Services', test: () => this.testServices() },
            { name: 'Firestore Access', test: () => this.testFirestoreAccess() },
            { name: 'Realtime Database Access', test: () => this.testDatabaseAccess() },
            { name: 'Authentication', test: () => this.testAuthentication() }
        ];

        for (const testCase of tests) {
            try {
                console.log(`🧪 Testing: ${testCase.name}`);
                const result = await testCase.test();
                console.log(`✅ ${testCase.name}: PASSED`, result);
            } catch (error) {
                console.error(`❌ ${testCase.name}: FAILED`, error.message);
                this.results[testCase.name.toLowerCase().replace(/\s+/g, '_')] = {
                    status: 'failed',
                    error: error.message
                };
            }
        }

        this.generateReport();
        return this.results;
    }

    /**
     * Test network connectivity
     */
    async testNetworkConnectivity() {
        const testUrls = [
            'https://www.google.com',
            'https://firebase.googleapis.com',
            'https://firestore.googleapis.com'
        ];

        for (const url of testUrls) {
            try {
                await fetch(url, { 
                    mode: 'no-cors', 
                    cache: 'no-cache',
                    timeout: 5000 
                });
                console.log(`✅ Network test passed for: ${url}`);
            } catch (error) {
                throw new Error(`Network connectivity failed for ${url}: ${error.message}`);
            }
        }

        this.results.network = { status: 'passed' };
        return 'Network connectivity OK';
    }

    /**
     * Test Firebase SDK loading
     */
    testSDKLoading() {
        const requiredSDKs = [
            { name: 'firebase', check: () => typeof firebase !== 'undefined' },
            { name: 'firebase.app', check: () => firebase && typeof firebase.app === 'function' },
            { name: 'firebase.auth', check: () => firebase && typeof firebase.auth === 'function' },
            { name: 'firebase.firestore', check: () => firebase && typeof firebase.firestore === 'function' },
            { name: 'firebase.database', check: () => firebase && typeof firebase.database === 'function' }
        ];

        const missing = [];
        for (const sdk of requiredSDKs) {
            if (!sdk.check()) {
                missing.push(sdk.name);
            }
        }

        if (missing.length > 0) {
            throw new Error(`Missing Firebase SDKs: ${missing.join(', ')}`);
        }

        this.results.sdk = { status: 'passed', version: firebase.SDK_VERSION };
        return `Firebase SDK loaded (v${firebase.SDK_VERSION})`;
    }

    /**
     * Test Firebase configuration
     */
    testConfiguration() {
        const config = {
            apiKey: "AIzaSyBVx5x8VGvB5rQ-g9Z6x8Y9kK7kH5hJ8Lz",
            authDomain: "qride-new-2025.firebaseapp.com",
            databaseURL: "https://qride-new-2025-default-rtdb.asia-southeast1.firebasedatabase.app",
            projectId: "qride-new-2025",
            storageBucket: "qride-new-2025.appspot.com",
            messagingSenderId: "436976225759",
            appId: "1:436976225759:web:53c5fe5ef8a7e7e045486a"
        };

        const requiredFields = ['apiKey', 'authDomain', 'projectId'];
        const missing = [];

        for (const field of requiredFields) {
            if (!config[field] || config[field].includes('XXXXXXXXXX')) {
                missing.push(field);
            }
        }

        if (missing.length > 0) {
            throw new Error(`Invalid Firebase configuration fields: ${missing.join(', ')}`);
        }

        this.results.config = { status: 'passed', projectId: config.projectId };
        return `Configuration valid for project: ${config.projectId}`;
    }

    /**
     * Test Firebase services initialization
     */
    async testServices() {
        try {
            // Initialize Firebase if not already done
            if (!firebase.apps.length) {
                const config = {
                    apiKey: "AIzaSyBVx5x8VGvB5rQ-g9Z6x8Y9kK7kH5hJ8Lz",
                    authDomain: "qride-new-2025.firebaseapp.com",
                    databaseURL: "https://qride-new-2025-default-rtdb.asia-southeast1.firebasedatabase.app",
                    projectId: "qride-new-2025",
                    storageBucket: "qride-new-2025.appspot.com",
                    messagingSenderId: "436976225759",
                    appId: "1:436976225759:web:53c5fe5ef8a7e7e045486a"
                };
                firebase.initializeApp(config);
            }

            const services = [
                { name: 'Auth', init: () => firebase.auth() },
                { name: 'Firestore', init: () => firebase.firestore() },
                { name: 'Database', init: () => firebase.database() }
            ];

            for (const service of services) {
                try {
                    service.init();
                    console.log(`✅ ${service.name} service initialized`);
                    this.results.services.push({ name: service.name, status: 'passed' });
                } catch (error) {
                    console.error(`❌ ${service.name} service failed:`, error);
                    this.results.services.push({ name: service.name, status: 'failed', error: error.message });
                }
            }

            return 'Firebase services initialized';
        } catch (error) {
            throw new Error(`Service initialization failed: ${error.message}`);
        }
    }

    /**
     * Test Firestore access
     */
    async testFirestoreAccess() {
        try {
            const firestore = firebase.firestore();
            
            // Test collection access
            const testRef = firestore.collection('_diagnostics_test');
            await testRef.limit(1).get();
            
            console.log('✅ Firestore access granted');
            return 'Firestore accessible';
        } catch (error) {
            if (error.code === 'permission-denied') {
                throw new Error('Firestore access denied - check security rules');
            } else if (error.code === 'unavailable') {
                throw new Error('Firestore service unavailable');
            } else {
                throw new Error(`Firestore test failed: ${error.message}`);
            }
        }
    }

    /**
     * Test Realtime Database access
     */
    async testDatabaseAccess() {
        try {
            const database = firebase.database();
            
            // Test connection info
            const snapshot = await database.ref('.info/connected').once('value');
            const isConnected = snapshot.val();
            
            if (!isConnected) {
                throw new Error('Realtime Database not connected');
            }
            
            console.log('✅ Realtime Database connected');
            return 'Realtime Database connected';
        } catch (error) {
            throw new Error(`Database test failed: ${error.message}`);
        }
    }

    /**
     * Test Authentication
     */
    async testAuthentication() {
        try {
            const auth = firebase.auth();
            
            // Test auth state listener
            return new Promise((resolve, reject) => {
                const timeout = setTimeout(() => {
                    reject(new Error('Auth state timeout'));
                }, 5000);
                
                const unsubscribe = auth.onAuthStateChanged(user => {
                    clearTimeout(timeout);
                    unsubscribe();
                    console.log('✅ Auth state accessible, user:', user ? 'signed in' : 'anonymous');
                    resolve('Authentication service accessible');
                }, error => {
                    clearTimeout(timeout);
                    unsubscribe();
                    reject(new Error(`Auth state error: ${error.message}`));
                });
            });
        } catch (error) {
            throw new Error(`Authentication test failed: ${error.message}`);
        }
    }

    /**
     * Generate diagnostic report
     */
    generateReport() {
        console.log('\n📋 FIREBASE DIAGNOSTIC REPORT');
        console.log('================================');
        
        const report = {
            timestamp: new Date().toISOString(),
            overall_status: 'unknown',
            details: this.results,
            recommendations: []
        };

        // Analyze results and provide recommendations
        if (this.results.network && this.results.network.status === 'failed') {
            report.recommendations.push('Check internet connection');
            report.overall_status = 'failed';
        }

        if (this.results.sdk && this.results.sdk.status === 'failed') {
            report.recommendations.push('Ensure Firebase SDK is properly loaded in HTML');
            report.overall_status = 'failed';
        }

        if (this.results.config && this.results.config.status === 'failed') {
            report.recommendations.push('Update Firebase configuration with valid credentials');
            report.overall_status = 'failed';
        }

        const failedServices = this.results.services.filter(s => s.status === 'failed');
        if (failedServices.length > 0) {
            report.recommendations.push(`Fix failed services: ${failedServices.map(s => s.name).join(', ')}`);
            report.overall_status = 'partial';
        }

        if (report.overall_status === 'unknown') {
            report.overall_status = 'passed';
        }

        console.log('Overall Status:', report.overall_status);
        console.log('Recommendations:', report.recommendations);
        console.log('\nDetailed Results:', this.results);

        // Save report to local storage for debugging
        localStorage.setItem('firebase_diagnostic_report', JSON.stringify(report));
        
        return report;
    }

    /**
     * Quick connection test
     */
    static async quickTest() {
        try {
            // Test 1: SDK loaded
            if (typeof firebase === 'undefined') {
                throw new Error('Firebase SDK not loaded');
            }

            // Test 2: Network
            await fetch('https://www.google.com', { mode: 'no-cors', timeout: 3000 });

            // Test 3: Initialize
            if (!firebase.apps.length) {
                firebase.initializeApp({
                    apiKey: "AIzaSyBVx5x8VGvB5rQ-g9Z6x8Y9kK7kH5hJ8Lz",
                    authDomain: "qride-new-2025.firebaseapp.com",
                    databaseURL: "https://qride-new-2025-default-rtdb.asia-southeast1.firebasedatabase.app",
                    projectId: "qride-new-2025",
                    storageBucket: "qride-new-2025.appspot.com",
                    messagingSenderId: "436976225759",
                    appId: "1:436976225759:web:53c5fe5ef8a7e7e045486a"
                });
            }

            console.log('✅ Quick Firebase test passed');
            return true;
        } catch (error) {
            console.error('❌ Quick Firebase test failed:', error.message);
            return false;
        }
    }
}

// Make available globally
window.FirebaseDebugger = FirebaseDebugger;

// Auto-run diagnostics if in debug mode
if (window.location.search.includes('debug=firebase')) {
    document.addEventListener('DOMContentLoaded', async () => {
        console.log('🔍 Auto-running Firebase diagnostics...');
        const debugger = new FirebaseDebugger();
        await debugger.runDiagnostics();
    });
}