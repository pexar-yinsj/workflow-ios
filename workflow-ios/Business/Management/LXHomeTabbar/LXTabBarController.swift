//
//  LXTabBarController.swift
//  workflow-ios
//
//  Created by Comic Zhang on 2024/10/17.
//

class LXTabBarController: UITabBarController {

    private let customTabBarView = UIView(frame: .zero)

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCustomTabBar()
        hideDefaultTabBar()
        configureTabBarItems()
    }

    // Hide default UITabBar
    private func hideDefaultTabBar() {
        tabBar.isHidden = true
    }

    private func setupCustomTabBar() {
        // Custom Tab Bar View with background and corner radius
        customTabBarView.backgroundColor = UIColor.white
        customTabBarView.layer.cornerRadius = 65 / 2  // Add rounded corners

        // Add the custom tab bar view to the main view
        customTabBarView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(customTabBarView)

        // Set up constraints for the custom tab bar (24 from sides and 34 from bottom)
        NSLayoutConstraint.activate([
            customTabBarView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            customTabBarView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            customTabBarView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -10),
            customTabBarView.heightAnchor.constraint(equalToConstant: 65)  // Adjust height as per design
        ])
    }

    private func configureTabBarItems() {
        let homeButton = createTabBarItem(
            title: NSLocalizedString("main_nav_home", comment: ""),
            normalImageName: "tabbar_home_nor",
            selectedImageName: "tabbar_home_sel",
            tag: 0
        )
        let moreButton = createTabBarItem(
            title: NSLocalizedString("main_nav_more", comment: ""),
            normalImageName: "tabbar_more_nor",
            selectedImageName: "tabbar_more_sel",
            tag: 1
        )

        // Stack view to hold the tab items
        let stackView = UIStackView(arrangedSubviews: [homeButton, moreButton])
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually

        stackView.translatesAutoresizingMaskIntoConstraints = false
        customTabBarView.addSubview(stackView)

        // Add constraints to the stack view inside the custom tab bar
        NSLayoutConstraint.activate([
            stackView.leadingAnchor.constraint(equalTo: customTabBarView.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: customTabBarView.trailingAnchor),
            stackView.topAnchor.constraint(equalTo: customTabBarView.topAnchor),
            stackView.bottomAnchor.constraint(equalTo: customTabBarView.bottomAnchor)
        ])
    }
    
    private func createTabBarItem(title: String, normalImageName: String, selectedImageName: String, tag: Int) -> UIButton {
        let button = CustomTabBarButton(type: .custom)
        button.tag = tag

        // Create the configuration for the button
        var config = UIButton.Configuration.plain()

        // Set the image for normal state
        config.image = UIImage(named: normalImageName)?.withRenderingMode(.alwaysOriginal)

        // Set the title
        config.title = title

        // Place the image on top and the title at the bottom
        config.imagePlacement = .top

        // Add padding between image and title (similar to edge insets)
        config.imagePadding = 5  // Space between the image and the title

        // Remove any background changes (by default, UIButton.Configuration uses no background)
        config.background.backgroundColor = .clear

        // Set the button’s default and selected state title attributes
        let normalTitle = AttributedString(title, attributes: AttributeContainer([.font: getLexarFont(type: .font_body_semibold4), .foregroundColor: getLexarColor(type: .color_text3)]))
        let selectedTitle = AttributedString(title, attributes: AttributeContainer([.font: getLexarFont(type: .font_body_regular4), .foregroundColor: getLexarColor(type: .color_text0)]))

        // Apply attributed title for normal and selected states
        button.setAttributedTitle(NSAttributedString(normalTitle), for: .normal)
        button.setAttributedTitle(NSAttributedString(selectedTitle), for: .selected)

        // Set the images for normal and selected states
        button.setImage(UIImage(named: normalImageName), for: .normal)
        button.setImage(UIImage(named: selectedImageName), for: .selected)

        // Apply the configuration to the button
        button.configuration = config

        // Add target action for switching tabs
        button.addTarget(self, action: #selector(tabBarItemTapped(_:)), for: .touchUpInside)

        return button
    }
    
    @objc private func tabBarItemTapped(_ sender: UIButton) {
        // Prevent repeated selection of the currently selected tab
        guard self.selectedIndex != sender.tag else { return }
        
        // Perform the cross-dissolve transition animation
        guard let fromView = selectedViewController?.view, let toView = viewControllers?[sender.tag].view else {
            return
        }
        
        fromView.superview?.addSubview(toView)
        UIView.transition(from: fromView, to: toView, duration: 0.3, options: [.transitionCrossDissolve, .showHideTransitionViews]) { _ in
            // Update the selected index and appearance after the animation completes
            self.selectedIndex = sender.tag
            self.updateSelectedTabAppearance(sender)
        }
    }

    private func updateSelectedTabAppearance(_ selectedButton: UIButton) {
        // Reset appearance for all buttons
        for subview in customTabBarView.subviews {
            if let stackView = subview as? UIStackView {
                for case let button as UIButton in stackView.arrangedSubviews {
                    button.isSelected = false
                }
            }
        }

        // Highlight the selected tab
        selectedButton.isSelected = true
    }
    
    func updateSelectedTabAppearance(for index: Int) {
        guard let buttons = (customTabBarView.subviews.first as? UIStackView)?.arrangedSubviews as? [UIButton] else { return }
        
        for button in buttons {
            button.isSelected = (button.tag == index)
        }
    }
}


class CustomTabBarButton: UIButton {
    override var isHighlighted: Bool {
        get { return false }  // Override to prevent highlighted state from changing appearance
        set { /* Do nothing to prevent appearance change */ }
    }
}
