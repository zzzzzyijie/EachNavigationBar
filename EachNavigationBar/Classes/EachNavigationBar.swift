//
//  EachNavigationBar.swift
//  EachNavigationBar
//
//  Created by Pircate(gao497868860@gmail.com) on 2018/3/28.
//  Copyright © 2018年 Pircate. All rights reserved.
//

import UIKit

open class EachNavigationBar: UINavigationBar {
    /// 记录修改过的属性
    var changed: Set<PartialKeyPath<EachNavigationBar>> = []
    
    /// automatically adjusts position when view layout
    open var automaticallyAdjustsPosition: Bool = true
    
    open override var barStyle: UIBarStyle {
        willSet {
            changed.insert(\.barStyle)
        }
    }
    
    /// Additional height for the navigation bar.
    open var additionalHeight: CGFloat = 0 {
        willSet {
            changed.insert(\.additionalHeight)
        }
        didSet {
            frame.size.height = resolvedBarHeight + _additionalHeight
            viewController?.adjustsSafeAreaInsets()
        }
    }
    
    /// Hides shadow image
    open var isShadowHidden: Bool = false {
        willSet {
            changed.insert(\.isShadowHidden)
        }
        didSet {
            guard let background = subviews.first else { return }
            background.clipsToBounds = isShadowHidden
        }
    }
    
    open var statusBarStyle: UIStatusBarStyle = .default {
        willSet {
            changed.insert(\.statusBarStyle)
        }
        didSet {
            superNavigationBar?.barStyle = superBarStyle
        }
    }
    
    /// Bar button item to use for the back button in the child navigation item.
    open var backBarButtonItem: BackBarButtonItem? {
        willSet {
            changed.insert(\.backBarButtonItem)
        }
        didSet {
            backBarButtonItem?.navigationController = viewController?.navigationController
            
            viewController?._navigationItem.leftBarButtonItem = backBarButtonItem
        }
    }
    
    /// Padding of navigation bar content view.
    open var layoutPaddings: UIEdgeInsets {
        get { _layoutPaddings }
        set {
            _layoutPaddings = newValue
            changed.insert(\.layoutPaddings)
        }
    }
    
    /// Additional view at the bottom of the navigation bar
    open var additionalView: UIView? {
        didSet {
            guard let additionalView = additionalView else {
                oldValue?.removeFromSuperview()
                return
            }
            
            setupAdditionalView(additionalView)
        }
    }
    
    open var shadow: Shadow = .none {
        willSet { changed.insert(\.shadow) }
        didSet { layer.apply(shadow) }
    }
    
    private var appearance: UINavigationBarAppearance {
        if let _appearance = _appearance as? UINavigationBarAppearance {
            return _appearance
        }
        
        let appearance = UINavigationBarAppearance()
        
        appearance.backgroundColor = self.barTintColor
        appearance.titleTextAttributes = self.titleTextAttributes ?? [:]
        appearance.largeTitleTextAttributes = self.largeTitleTextAttributes ?? [:]
        
        _appearance = appearance
        
        return appearance
    }
    
    private var _appearance: Any?
    
    private var _alpha: CGFloat = 1
    
    private var _layoutPaddings: UIEdgeInsets = .barLayoutPaddings
    
    private var _contentView: UIView?
    
    private weak var viewController: UIViewController?
    
    public convenience init(viewController: UIViewController) {
        self.init()
        self.viewController = viewController
        setItems([viewController._navigationItem], animated: false)
    }
    
    open override func layoutSubviews() {
        super.layoutSubviews()
        
        _layoutSubviews()
    }
}

// MARK: - override
extension EachNavigationBar {
    
    open override var isHidden: Bool {
        willSet {
            changed.insert(\.isHidden)
        }
        didSet {
            viewController?.adjustsSafeAreaInsets()
        }
    }
    
    open override var isTranslucent: Bool {
        willSet {
            changed.insert(\.isTranslucent)
        }
        didSet {
            guard !isTranslucent else { return }
            
            appearance.backgroundEffect = nil
            updateAppearance(appearance)
        }
    }
    
    open override var alpha: CGFloat {
        get { return super.alpha }
        set {
            _alpha = newValue
            
            layer.shadowOpacity = newValue < 1 ? 0 : shadow.opacity
            
            if let background = subviews.first {
                background.alpha = newValue
            }
            
            changed.insert(\.alpha)
        }
    }
    
    open override var tintColor: UIColor! {
        willSet {
            changed.insert(\.tintColor)
        }
    }
    
    open override var barTintColor: UIColor? {
        willSet {
            changed.insert(\.barTintColor)
        }
        didSet {
            appearance.backgroundColor = barTintColor
            updateAppearance(appearance)
        }
    }
    
    /// map to barTintColor
    open override var backgroundColor: UIColor? {
        get { return super.backgroundColor }
        set { barTintColor = newValue }
    }
    
    open override var shadowImage: UIImage? {
        willSet {
            changed.insert(\.shadowImage)
        }
        didSet {
            appearance.shadowImage = shadowImage
            updateAppearance(appearance)
        }
    }
    
    open override var titleTextAttributes: [NSAttributedString.Key: Any]? {
        willSet {
            changed.insert(\.titleTextAttributes)
        }
        didSet {
            appearance.titleTextAttributes = titleTextAttributes ?? [:]
            updateAppearance(appearance)
        }
    }
    
    open override var prefersLargeTitles: Bool {
        get { return super.prefersLargeTitles }
        set {
            super.prefersLargeTitles = newValue
            
            superNavigationBar?.prefersLargeTitles = newValue
            
            changed.insert(\.prefersLargeTitles)
            
            updateAppearance(appearance)
        }
    }
    
    open override var largeTitleTextAttributes: [NSAttributedString.Key: Any]? {
        get { return super.largeTitleTextAttributes }
        set {
            super.largeTitleTextAttributes = newValue
            
            viewController?.navigationItem.title = viewController?._navigationItem.title
            superNavigationBar?.largeTitleTextAttributes = newValue
            
            changed.insert(\.largeTitleTextAttributes)
            
            appearance.largeTitleTextAttributes = newValue ?? [:]
            updateAppearance(appearance)
        }
    }
    
    open override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        if super.point(inside: point, with: event) { return true }
        
        return additionalView?.frame.contains(point) ?? false
    }
    
    open override func setBackgroundImage(
        _ backgroundImage: UIImage?,
        for barPosition: UIBarPosition,
        barMetrics: UIBarMetrics
    ) {
        super.setBackgroundImage(backgroundImage, for: barPosition, barMetrics: barMetrics)
        
        appearance.backgroundImage = backgroundImage
        updateAppearance(appearance)
    }
}

extension EachNavigationBar {
    
    var superBarStyle: UIBarStyle {
        return statusBarStyle == .lightContent ? .black : .default
    }
    
    var _additionalHeight: CGFloat {
        guard !isLargeTitleShown else {
            return 0
        }
        
        return additionalHeight
    }
    
    var barMinY: CGFloat {
        if let superNavigationBar = superNavigationBar, superNavigationBar.frame.minY > 0 {
            return superNavigationBar.frame.minY
        }
        
        let hostWindow = window ?? viewController?.viewIfLoaded?.window
            ?? UIApplication.shared.windows.first { $0.isKeyWindow }
        return hostWindow?.windowScene?.statusBarManager?.statusBarFrame.maxY ?? 0
    }
    
    func adjustsLayout() {
        guard let navigationBar = superNavigationBar else { return }
        
        var target = navigationBar.frame
        if let container = viewController?.navigationController,
           container._configuration.usesContainerSafeArea, let host = superview {
            // Keep the bar attached to the page as it slides during a push or pop.
            // A page can receive viewWillAppear before its own insets are populated.
            let safeFrame = host.window == nil && host.bounds.size == container.view.bounds.size
                ? container.view.safeAreaLayoutGuide.layoutFrame
                : host.safeAreaLayoutGuide.layoutFrame
            target.origin.x = safeFrame.minX
            target.size.width = safeFrame.width
            if !automaticallyAdjustsPosition {
                target.origin.y = frame.minY
            } else if navigationBar.bounds.height > 0 {
                target.origin.y = navigationBar.convert(navigationBar.bounds, to: host).minY
            } else {
                let top = container.view.bounds.minY + container.view.safeAreaInsets.top
                target.origin.y = host.window == nil
                    ? host.bounds.minY + container.view.safeAreaInsets.top
                    : container.view.convert(CGPoint(x: 0, y: top), to: host).y
            }
        } else if automaticallyAdjustsPosition {
            target.origin.y = barMinY
        } else {
            target.origin = frame.origin
        }
        target.size.height = resolvedBarHeight + _additionalHeight
        if frame != target {
            frame = target
        }
        // The host can resize without changing the width of its safe area.
        if viewController?.navigationController?._configuration.usesContainerSafeArea == true {
            setNeedsLayout()
        }
    }
}

// MARK: - private
private extension EachNavigationBar {
    
    var superNavigationBar: UINavigationBar? {
        return viewController?.navigationController?.navigationBar
    }
    
    var contentView: UIView? {
        if let contentView = _contentView { return contentView }
        
        _contentView = subviews.first {
            String(describing: $0.classForCoder) == "_UINavigationBarContentView"
        }
        
        return _contentView
    }
    
    var isLargeTitleShown: Bool {
        return prefersLargeTitles && viewController?._navigationItem.largeTitleDisplayMode != .never
    }
    
    var resolvedBarHeight: CGFloat {
        let height = superNavigationBar?.frame.height ?? .navigationBarHeight
        if height == 0, viewController?.navigationController?._configuration.usesContainerSafeArea == true {
            return .navigationBarHeight
        }
        return height
    }
    
    func _layoutSubviews() {
        guard let background = subviews.first else { return }
        background.alpha = _alpha
        background.clipsToBounds = isShadowHidden
        // Only the background extends under side insets. Keep controls and hit testing
        // within the bar, in the coordinate space of the transitioning page.
        var rect = bounds
        if viewController?.navigationController?._configuration.usesContainerSafeArea == true,
           let host = superview, !host.bounds.isEmpty {
            let page = convert(host.bounds, from: host)
            rect.origin.x = page.minX
            rect.size.width = page.width
            rect.origin.y = min(bounds.minY, page.minY)
        } else {
            rect.origin.y = -max(0, barMinY)
        }
        rect.size.height = bounds.maxY - rect.minY
        background.frame = rect
        
        adjustsLayoutMargins()
    }
    
    func adjustsLayoutMargins() {
        layoutMargins = .barLayoutMargins
        
        guard let contentView = contentView else { return }
        
        contentView.frame = CGRect(
            x: layoutPaddings.left - layoutMargins.left,
            y: isLargeTitleShown ? 0 : additionalHeight,
            width: layoutMargins.left
                + layoutMargins.right
                - layoutPaddings.left
                - layoutPaddings.right
                + contentView.frame.width,
            height: contentView.frame.height
        )
    }
    
    func setupAdditionalView(_ additionalView: UIView) {
        addSubview(additionalView)
        additionalView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            additionalView.topAnchor.constraint(equalTo: bottomAnchor),
            additionalView.leftAnchor.constraint(equalTo: leftAnchor),
            additionalView.widthAnchor.constraint(equalTo: widthAnchor),
            additionalView.heightAnchor.constraint(equalToConstant: additionalView.frame.height)
        ])
    }
    
    func updateAppearance(_ appearance: UINavigationBarAppearance) {
        self.standardAppearance = appearance
        self.compactAppearance = appearance
        self.scrollEdgeAppearance = appearance
    }
}
