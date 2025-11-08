#!/bin/bash

echo "🔄 Rolling back friend request fix..."

# Restore backups
cp lib/api/social_service_backup.dart lib/api/social_service.dart
cp firestore.rules.backup firestore.rules

# Redeploy original rules
firebase deploy --only firestore:rules

# Clean build
flutter clean
flutter pub get

echo "✅ Rollback complete"
