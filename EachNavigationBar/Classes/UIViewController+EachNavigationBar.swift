//
//  UIViewController+EachNavigationBar.swift
//  EachNavigationBar
//
//  Created by Pircate(gao497868860@gmail.com) on 2018/3/26.
//  Copyright © 2018年 Pircate. All rights reserved.
//

import UIKit

public extension UIViewController {
    
    func adjustsNavigationBarLayout() {
        _navigationBar.adjustsLayout()
        if navigationController?._configuration.usesContainerSafeArea == true {
            adjustsSafeAreaInsets()
        }
        _navigationBar.setNeedsLayout()
    }
    
    @objc
    func adjustsNavigationBarConfiguration() {
        guard let navigationController = navigationController else { return }
        _navigationItem.update(navigationController._configuration)
        _navigationBar.update(navigationController._configuration)
    }
}

public extension UINavigationController {
    
    @objc
    override func adjustsNavigationBarConfiguration() {
        viewControllers.forEach {
            $0.adjustsNavigationBarConfiguration()
        }
    }
}

extension UIViewController {

    func setupNavigationBarWhenViewDidLoad() {
        guard let navigationController = navigationController else { return }
        
        navigationController.sendNavigationBarToBack()
        view.addSubview(_navigationBar)
        
        _navigationItem.apply(navigationController._configuration)
        _navigationBar.apply(navigationController._configuration)
        
        let viewControllers = navigationController.viewControllers
        
        guard viewControllers.count > 1 else { return }
        
        guard let backItem = navigationController._configuration.backItem else {
            _navigationBar.backBarButtonItem = buildBackBarButtonItem(viewControllers)
            return
        }
        
        _navigationBar.backBarButtonItem = BackBarButtonItem(from: backItem)
    }
    
    func updateNavigationBarWhenViewWillAppear() {
        guard let navigationBar = navigationController?.navigationBar else { return }
        navigationBar.barStyle = _navigationBar.superBarStyle
        navigationBar.isHidden = _navigationBar.isHidden
        if navigationController?._configuration.usesContainerSafeArea == true {
            // Position the incoming bar before UIKit lays out the page for the transition.
            _navigationBar.adjustsLayout()
        }
        adjustsSafeAreaInsets()
        navigationItem.title = _navigationItem.title
        navigationItem.largeTitleDisplayMode = _navigationItem.largeTitleDisplayMode
        navigationBar.prefersLargeTitles = _navigationBar.prefersLargeTitles
        navigationBar.largeTitleTextAttributes = _navigationBar.largeTitleTextAttributes
        view.bringSubviewToFront(_navigationBar)
    }
    
    func adjustsSafeAreaInsets() {
        guard let host = viewIfLoaded, _navigationBar.superview === host else { return }
        let height = _navigationBar.additionalView?.frame.height ?? 0
        let extra = _navigationBar._additionalHeight + height
        let top: CGFloat
        if let container = navigationController, container._configuration.usesContainerSafeArea {
            if _navigationBar.isHidden {
                top = 0
            } else if container.navigationBar.bounds.height == 0 {
                // During a push, the host may not yet reflect the last additional inset.
                // Measure both bars in the container instead of feeding that inset back in.
                guard let parent = container.viewIfLoaded else { return }
                let systemBar = container.navigationBar
                let systemBottom = systemBar.convert(systemBar.bounds, to: parent).maxY
                let safeTop = parent.bounds.minY + parent.safeAreaInsets.top
                let contentTop = max(safeTop, systemBottom)
                let barBottom: CGFloat
                if _navigationBar.automaticallyAdjustsPosition {
                    barBottom = safeTop + CGFloat.navigationBarHeight + extra
                } else {
                    barBottom = host.convert(_navigationBar.frame, to: parent).maxY + height
                }
                top = max(extra, barBottom - contentTop)
            } else {
                top = extra
            }
        } else {
            top = _navigationBar.isHidden ? -host.safeAreaInsets.top : extra
        }
        if additionalSafeAreaInsets.top != top {
            additionalSafeAreaInsets.top = top
        }
    }
}

private extension UIViewController {
    
    func buildBackBarButtonItem(_ viewControllers: [UIViewController]) -> BackBarButtonItem {
        let count = viewControllers.count
        
        let backButton = UIButton(type: .system)
        let image = UIImage(named: "navigation_back_default", in: Bundle.current, compatibleWith: nil)
        backButton.setImage(image, for: .normal)
        
        if let title = viewControllers[count - 2]._navigationItem.title {
            let maxWidth = min(UIScreen.main.bounds.width, UIScreen.main.bounds.height) / 3
            let width = (title as NSString).boundingRect(
                with: CGSize(width: maxWidth, height: 20),
                options: NSStringDrawingOptions.usesFontLeading,
                attributes: [.font: UIFont.boldSystemFont(ofSize: 17)],
                context: nil
            ).size.width
            backButton.setTitle(width < maxWidth ? title : "Back", for: .normal)
        } else {
            backButton.setTitle("Back", for: .normal)
        }
        backButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
        backButton.contentEdgeInsets = .init(top: 0, left: -8, bottom: 0, right: 8)
        backButton.sizeToFit()
    
        return BackBarButtonItem(style: .custom(backButton))
    }
}

private extension EachNavigationBar {
    
    func apply(_ configuration: UINavigationController.Configuration) {
        isHidden = configuration.isHidden
        alpha = configuration.alpha
        isTranslucent = configuration.isTranslucent
        barTintColor = configuration.barTintColor
        tintColor = configuration.tintColor
        
        titleTextAttributes = configuration.titleTextAttributes
        shadowImage = configuration.shadowImage
        setBackgroundImage(
            configuration.background.image,
            for: configuration.background.barPosition,
            barMetrics: configuration.background.barMetrics
        )
        
        barStyle = configuration.barStyle
        statusBarStyle = configuration.statusBarStyle
        
        additionalHeight = configuration.additionalHeight
        
        isShadowHidden = configuration.isShadowHidden
        
        if let shadow = configuration.shadow {
            self.shadow = shadow
        }
        
        layoutPaddings = configuration.layoutPaddings
        prefersLargeTitles = configuration.prefersLargeTitles
        largeTitleTextAttributes = configuration.largeTitle.textAttributes
        
        // 清空修改记录
        changed.removeAll()
    }
    
    func update(_ configuration: UINavigationController.Configuration) {
        let original = changed
        
        if !changed.contains(\.isHidden) {
            isHidden = configuration.isHidden
        }
        if !changed.contains(\.alpha) {
            alpha = configuration.alpha
        }
        if !changed.contains(\.isTranslucent) {
            isTranslucent = configuration.isTranslucent
        }
        if !changed.contains(\.barTintColor) {
            barTintColor = configuration.barTintColor
        }
        if !changed.contains(\.tintColor) {
            tintColor = configuration.tintColor
        }
        if !changed.contains(\.titleTextAttributes) {
            titleTextAttributes = configuration.titleTextAttributes
        }
        if !changed.contains(\.shadowImage) {
            shadowImage = configuration.shadowImage
        }
        let backgroundImage = backgroundImage(
            for: configuration.background.barPosition,
            barMetrics: configuration.background.barMetrics
        )
        if backgroundImage == nil {
            setBackgroundImage(
                configuration.background.image,
                for: configuration.background.barPosition,
                barMetrics: configuration.background.barMetrics
            )
        }
        if !changed.contains(\.barStyle) {
            barStyle = configuration.barStyle
        }
        if !changed.contains(\.statusBarStyle) {
            statusBarStyle = configuration.statusBarStyle
        }
        if !changed.contains(\.additionalHeight) {
            additionalHeight = configuration.additionalHeight
        }
        if !changed.contains(\.isShadowHidden) {
            isShadowHidden = configuration.isShadowHidden
        }
        if !changed.contains(\.shadow) {
            if let shadow = configuration.shadow {
                self.shadow = shadow
            }
        }
        
        if !changed.contains(\.layoutPaddings) {
            layoutPaddings = configuration.layoutPaddings
        }
        if !changed.contains(\.prefersLargeTitles) {
            prefersLargeTitles = configuration.prefersLargeTitles
        }
        if !changed.contains(\.largeTitleTextAttributes) {
            largeTitleTextAttributes = configuration.largeTitle.textAttributes
        }
        
        // 恢复原始记录
        changed = original
    }
}

private extension EachNavigationItem {
    
    func apply(_ configuration: UINavigationController.Configuration) {
        largeTitleDisplayMode = configuration.largeTitle.displayMode
        
        // 清空修改记录
        changed.removeAll()
    }
    
    func update(_ configuration: UINavigationController.Configuration) {
        let original = changed
        
        if !changed.contains(\.largeTitleDisplayMode) {
            largeTitleDisplayMode = configuration.largeTitle.displayMode
        }
        
        // 恢复原始记录
        changed = original
    }
}

private extension Bundle {
    
    static var current: Bundle? {
        guard let resourcePath = Bundle(for: EachNavigationBar.self).resourcePath,
              let bundle = Bundle(path: "\(resourcePath)/EachNavigationBar.bundle") else {
            return nil
        }
        return bundle
    }
}

private extension BackBarButtonItem {
    
    convenience init(from backItem: UINavigationController.Configuration.BackItem) {
        switch backItem.style {
        case .title(let title):
            self.init(style: .title(title), tintColor: backItem.tintColor)
        case .image(let image):
            self.init(style: .image(image), tintColor: backItem.tintColor)
        }
    }
}
