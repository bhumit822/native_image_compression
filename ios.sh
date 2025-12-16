


 
fvm flutter clean
 fvm flutter pub get
#  flutter gen-l10n
rm -rf ios/Podfile.lock
rm -rf ios/Pods
rm -rf ios/.symlinks

cd ios
pod install --repo-update

# fvm flutter run 


#  flutter build ipa --release
# cd ..

