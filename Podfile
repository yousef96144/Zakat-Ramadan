
platform :ios, '16.2'

target 'Zakat Ramadan' do

  use_frameworks! :linkage => :static

  # UI
  pod 'IBAnimatable'

  # Firebase
  pod 'FirebaseAppCheck'
  pod 'FirebaseCore'
  pod 'FirebaseAuth'
  pod 'FirebaseFirestore'

end

post_install do |installer|

  installer.pods_project.targets.each do |target|

    target.build_configurations.each do |config|

      current_target = config.build_settings['IPHONEOS_DEPLOYMENT_TARGET']

      if current_target.nil? ||
         Gem::Version.new(current_target) < Gem::Version.new('16.2')

        config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.2'

      end

    end

  end

end
