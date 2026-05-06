//
//  ContentView.swift
//  Anchor
//

import SwiftUI

struct ContentView: View {
  @StateObject private var game = BlackjackGame()
  @AppStorage("cardSkin") private var cardSkinRaw: String = CardSkin.realistic.rawValue
  @State private var showSkinPicker = true

  private var selectedSkin: CardSkin {
    CardSkin(rawValue: cardSkinRaw) ?? .realistic
  }

  var body: some View {
    ZStack {
      tableBackground

      VStack(spacing: 18) {
        header

        Spacer(minLength: 8)

        HandSection(
          title: "Dealer",
          value: dealerValueText,
          cards: game.dealerHand,
          hiddenCardIndex: game.gameState == .playing ? 1 : nil,
          skin: selectedSkin
        )

        statusView
          .frame(height: 42)

        HandSection(
          title: "Player",
          value: playerValueText,
          cards: game.playerHand,
          hiddenCardIndex: nil,
          skin: selectedSkin
        )

        Spacer(minLength: 10)

        controls
      }
      .padding(.horizontal, 24)
      .padding(.top, 20)
      .padding(.bottom, 26)
      .animation(.spring(response: 0.45, dampingFraction: 0.82), value: game.playerHand)
      .animation(.spring(response: 0.45, dampingFraction: 0.82), value: game.dealerHand)
      .animation(.easeInOut(duration: 0.2), value: game.gameState)

      if showSkinPicker {
        SkinPickerOverlay(
          selectedSkinRaw: $cardSkinRaw,
          totalHandsPlayed: game.totalHandsPlayed,
          onContinue: {
            hapticFeedback()
            withAnimation(.easeInOut(duration: 0.25)) {
              showSkinPicker = false
            }
          }
        )
        .transition(.opacity)
      }
    }
    .preferredColorScheme(.dark)
  }

  private var header: some View {
    HStack(alignment: .center) {
      VStack(alignment: .leading, spacing: 4) {
        Text("ANCHOR")
          .font(.system(size: 32, weight: .heavy, design: .rounded))
          .foregroundStyle(primaryText)
          .shadow(color: selectedSkin.isTerminal ? primaryText.opacity(0.5) : .clear, radius: 5)
        Text("Hands played: \(game.totalHandsPlayed)")
          .font(.system(size: 15, weight: .semibold, design: .rounded))
          .foregroundStyle(secondaryText)
      }

      Spacer()

      Button {
        hapticFeedback()
        withAnimation(.easeInOut(duration: 0.2)) {
          showSkinPicker = true
        }
      } label: {
        Text(selectedSkin.displayName)
          .font(.system(size: 14, weight: .bold, design: .rounded))
          .foregroundStyle(
            selectedSkin.isTerminal ? primaryText : Color(red: 0.13, green: 0.18, blue: 0.17)
          )
          .padding(.horizontal, 14)
          .padding(.vertical, 10)
          .background(
            selectedSkin.isTerminal ? .black.opacity(0.72) : .white.opacity(0.9), in: Capsule()
          )
          .overlay(
            Capsule()
              .strokeBorder(
                selectedSkin.isTerminal ? primaryText.opacity(0.55) : .clear, lineWidth: 1)
          )
      }
      .buttonStyle(.plain)
    }
  }

  private var statusView: some View {
    Group {
      if case .gameOver(let result) = game.gameState {
        Text(statusText(for: result))
          .font(.system(size: 24, weight: .heavy, design: .rounded))
          .foregroundStyle(primaryText)
          .padding(.horizontal, 20)
          .padding(.vertical, 8)
          .background(statusBackground, in: Capsule())
          .transition(.scale.combined(with: .opacity))
      } else if game.gameState == .playing {
        Text("Choose your move")
          .font(.system(size: 16, weight: .bold, design: .rounded))
          .foregroundStyle(secondaryText)
      } else if game.gameState == .dealerTurn {
        Text("Dealer plays")
          .font(.system(size: 16, weight: .bold, design: .rounded))
          .foregroundStyle(secondaryText)
      }
    }
  }

  private var controls: some View {
    VStack(spacing: 12) {
      if game.gameState == .playing {
        HStack(spacing: 14) {
          tableButton(
            "Hit", style: selectedSkin.isTerminal ? .terminal(selectedSkin.terminalColor) : .light
          ) {
            hapticFeedback()
            game.hit()
          }
          tableButton(
            "Stand",
            style: selectedSkin.isTerminal ? .terminalDark(selectedSkin.terminalColor) : .dark
          ) {
            hapticFeedback()
            game.stand()
          }
        }
      } else {
        tableButton(
          game.gameState == .betting ? "Deal" : "New hand",
          style: selectedSkin.isTerminal ? .terminal(selectedSkin.terminalColor) : .light
        ) {
          hapticFeedback()
          withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
            game.startNewHand()
          }
        }
      }
    }
  }

  private var tableBackground: some View {
    Group {
      if selectedSkin.isTerminal {
        TerminalBackground(phosphor: selectedSkin.terminalColor)
      } else {
        ZStack {
          LinearGradient(
            colors: [
              Color(red: 0.03, green: 0.28, blue: 0.18),
              Color(red: 0.05, green: 0.42, blue: 0.25),
              Color(red: 0.02, green: 0.20, blue: 0.14),
            ], startPoint: .topLeading, endPoint: .bottomTrailing
          )
          .ignoresSafeArea()

          RadialGradient(
            colors: [
              Color.white.opacity(0.16),
              Color.clear,
            ], center: .center, startRadius: 30, endRadius: 360
          )
          .ignoresSafeArea()

          TableFeltPattern()
            .stroke(Color.white.opacity(0.035), lineWidth: 1)
            .ignoresSafeArea()
        }
      }
    }
  }

  private var dealerValueText: String {
    if game.dealerHand.isEmpty { return "--" }
    if game.gameState == .playing {
      let first = game.dealerHand.first?.rank.value ?? 0
      return "\(first) + ?"
    }
    return "\(game.calculateHandValue(game.dealerHand))"
  }

  private var playerValueText: String {
    if game.playerHand.isEmpty { return "--" }
    return "\(game.calculateHandValue(game.playerHand))"
  }

  private var primaryText: Color {
    selectedSkin.isTerminal ? selectedSkin.terminalColor : .white
  }

  private var secondaryText: Color {
    selectedSkin.isTerminal ? primaryText.opacity(0.72) : .white.opacity(0.72)
  }

  private var statusBackground: Color {
    selectedSkin.isTerminal ? Color.black.opacity(0.7) : .white.opacity(0.13)
  }

  private func statusText(for result: BlackjackGame.GameResult) -> String {
    switch result {
    case .playerWins:
      return "You win"
    case .dealerWins:
      return "Dealer wins"
    case .push:
      return "Push"
    case .playerBlackjack:
      return "Blackjack"
    }
  }

  @ViewBuilder
  private func tableButton(_ title: String, style: TableButtonStyle, action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      Text(title.uppercased())
        .font(.system(size: 17, weight: .heavy, design: .rounded))
        .foregroundStyle(style.foreground)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 17)
        .background(style.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
          RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(style.border, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.18), radius: 8, x: 0, y: 4)
    }
    .buttonStyle(.plain)
  }

  private func hapticFeedback() {
    let impact = UIImpactFeedbackGenerator(style: .light)
    impact.impactOccurred()
  }
}

private struct HandSection: View {
  let title: String
  let value: String
  let cards: [Card]
  let hiddenCardIndex: Int?
  let skin: CardSkin

  var body: some View {
    VStack(spacing: 12) {
      HStack {
        Text(title.uppercased())
          .font(.system(size: 14, weight: .heavy, design: .rounded))
          .foregroundStyle(labelColor.opacity(0.74))
        Spacer()
        Text("Value: \(value)")
          .font(.system(size: 15, weight: .bold, design: .rounded))
          .foregroundStyle(labelColor.opacity(0.9))
      }
      .padding(.horizontal, 10)

      Group {
        if skin.isTerminal {
          TerminalHandReadout(title: title, value: value, phosphor: skin.terminalColor)
        } else {
          HStack(spacing: -18) {
            if cards.isEmpty {
              EmptyHandPlaceholder(skin: skin)
            } else {
              ForEach(cards.indices, id: \.self) { index in
                let centerOffset = CGFloat(index) - CGFloat(cards.count - 1) / 2
                CardView(card: cards[index], isHidden: hiddenCardIndex == index, skin: skin)
                  .offset(y: abs(centerOffset) * 4)
                  .rotationEffect(.degrees(Double(centerOffset) * 3.5))
                  .zIndex(Double(index))
              }
            }
          }
        }
      }
      .frame(height: 126)
      .frame(maxWidth: .infinity)
      .padding(.horizontal, 12)
      .background(
        sectionBackground, in: RoundedRectangle(cornerRadius: sectionRadius, style: .continuous)
      )
      .overlay(
        RoundedRectangle(cornerRadius: sectionRadius, style: .continuous)
          .strokeBorder(sectionBorder, lineWidth: 1)
      )
    }
  }

  private var labelColor: Color {
    skin.isTerminal ? skin.terminalColor : .white
  }

  private var sectionBackground: Color {
    skin.isTerminal ? Color.black.opacity(0.58) : .white.opacity(0.08)
  }

  private var sectionBorder: Color {
    skin.isTerminal ? labelColor.opacity(0.32) : .white.opacity(0.1)
  }

  private var sectionRadius: CGFloat {
    skin.isTerminal ? 6 : 18
  }
}

private struct TerminalHandReadout: View {
  let title: String
  let value: String
  let phosphor: Color

  var body: some View {
    VStack(spacing: 8) {
      Text("> \(title.uppercased()) VALUE")
        .font(.system(size: 14, weight: .bold, design: .monospaced))
        .foregroundStyle(phosphor.opacity(0.62))

      Text(value)
        .font(.system(size: 44, weight: .bold, design: .monospaced))
        .foregroundStyle(phosphor)
        .shadow(color: phosphor.opacity(0.55), radius: 5)
        .minimumScaleFactor(0.55)
        .lineLimit(1)
    }
    .frame(height: 126)
    .frame(maxWidth: .infinity)
  }
}

private struct EmptyHandPlaceholder: View {
  let skin: CardSkin

  var body: some View {
    RoundedRectangle(cornerRadius: 10, style: .continuous)
      .strokeBorder(
        placeholderColor.opacity(0.36), style: StrokeStyle(lineWidth: 1.5, dash: [7, 7])
      )
      .frame(width: 76, height: 112)
      .overlay(
        Text("DEAL")
          .font(.system(size: 12, weight: .heavy, design: .rounded))
          .foregroundStyle(placeholderColor.opacity(0.48))
      )
  }

  private var placeholderColor: Color {
    skin.isTerminal ? skin.terminalColor : .white
  }
}

private struct SkinPickerOverlay: View {
  @Binding var selectedSkinRaw: String
  let totalHandsPlayed: Int
  let onContinue: () -> Void

  var body: some View {
    ZStack {
      LinearGradient(
        colors: [
          Color(red: 0.92, green: 0.91, blue: 0.87),
          Color(red: 0.78, green: 0.82, blue: 0.82),
        ], startPoint: .topLeading, endPoint: .bottomTrailing
      )
      .ignoresSafeArea()

      VStack(spacing: 24) {
        Spacer(minLength: 28)

        VStack(spacing: 8) {
          Text("ANCHOR")
            .font(.system(size: 42, weight: .heavy, design: .rounded))
            .foregroundStyle(Color(red: 0.12, green: 0.15, blue: 0.16))
          Text("Hands played: \(totalHandsPlayed)")
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(Color(red: 0.32, green: 0.36, blue: 0.36))
        }

        VStack(spacing: 16) {
          HStack(spacing: 14) {
            ForEach(CardSkin.allCases) { skin in
              skinChoice(skin)
            }
          }

          Button(action: onContinue) {
            Text("Continue")
              .font(.system(size: 17, weight: .heavy, design: .rounded))
              .foregroundStyle(.white)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 16)
              .background(
                Color(red: 0.12, green: 0.15, blue: 0.16),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
          }
          .buttonStyle(.plain)
        }
        .padding(18)
        .background(
          .white.opacity(0.62), in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
          RoundedRectangle(cornerRadius: 22, style: .continuous)
            .strokeBorder(.white.opacity(0.78), lineWidth: 1)
        )
        .padding(.horizontal, 22)

        Spacer()
      }
    }
  }

  private func skinChoice(_ skin: CardSkin) -> some View {
    let isSelected = selectedSkinRaw == skin.rawValue

    return Button {
      withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
        selectedSkinRaw = skin.rawValue
      }
    } label: {
      VStack(spacing: 12) {
        ZStack {
          CardView(card: Card(suit: .spades, rank: .ace), skin: skin)
            .scaleEffect(0.76)
          CardView(card: Card(suit: .diamonds, rank: .queen), skin: skin)
            .scaleEffect(0.76)
            .offset(x: 24, y: 12)
        }
        .frame(height: 106)

        Text(skin.displayName)
          .font(.system(size: 14, weight: .heavy, design: .rounded))
          .foregroundStyle(Color(red: 0.13, green: 0.18, blue: 0.17))
      }
      .frame(maxWidth: .infinity)
      .padding(.vertical, 14)
      .background(
        isSelected ? Color.white : Color.white.opacity(0.42),
        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 18, style: .continuous)
          .strokeBorder(
            isSelected ? Color(red: 0.10, green: 0.32, blue: 0.24) : Color.clear, lineWidth: 2)
      )
      .scaleEffect(isSelected ? 1 : 0.97)
    }
    .buttonStyle(.plain)
  }
}

private struct TableFeltPattern: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let spacing: CGFloat = 24
    var x = rect.minX - rect.height

    while x < rect.maxX + rect.height {
      path.move(to: CGPoint(x: x, y: rect.minY))
      path.addLine(to: CGPoint(x: x + rect.height, y: rect.maxY))
      x += spacing
    }

    return path
  }
}

private struct TerminalBackground: View {
  let phosphor: Color

  var body: some View {
    ZStack {
      Color(red: 0.006, green: 0.011, blue: 0.008)
        .ignoresSafeArea()

      RadialGradient(
        colors: [
          phosphor.opacity(0.18),
          Color.clear,
        ], center: .center, startRadius: 20, endRadius: 390
      )
      .ignoresSafeArea()

      TerminalGrid()
        .stroke(phosphor.opacity(0.06), lineWidth: 1)
        .ignoresSafeArea()

      TerminalScanlines()
        .fill(Color.black.opacity(0.28), style: FillStyle(eoFill: true))
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
  }
}

private struct TerminalGrid: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let spacing: CGFloat = 18
    var x = rect.minX

    while x <= rect.maxX {
      path.move(to: CGPoint(x: x, y: rect.minY))
      path.addLine(to: CGPoint(x: x, y: rect.maxY))
      x += spacing
    }

    var y = rect.minY
    while y <= rect.maxY {
      path.move(to: CGPoint(x: rect.minX, y: y))
      path.addLine(to: CGPoint(x: rect.maxX, y: y))
      y += spacing
    }

    return path
  }
}

private struct TerminalScanlines: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let spacing: CGFloat = 5
    var y = rect.minY

    while y < rect.maxY {
      path.addRect(CGRect(x: rect.minX, y: y, width: rect.width, height: 1))
      y += spacing
    }

    return path
  }
}

private enum TableButtonStyle {
  case light
  case dark
  case terminal(Color)
  case terminalDark(Color)

  var foreground: Color {
    switch self {
    case .light:
      return Color(red: 0.08, green: 0.13, blue: 0.12)
    case .dark:
      return .white
    case .terminal(let color), .terminalDark(let color):
      return color
    }
  }

  var background: Color {
    switch self {
    case .light:
      return Color.white.opacity(0.92)
    case .dark:
      return Color(red: 0.08, green: 0.13, blue: 0.12).opacity(0.92)
    case .terminal:
      return Color(red: 0.02, green: 0.05, blue: 0.03).opacity(0.92)
    case .terminalDark:
      return Color.black.opacity(0.82)
    }
  }

  var border: Color {
    switch self {
    case .light:
      return Color.white.opacity(0.64)
    case .dark:
      return Color.white.opacity(0.12)
    case .terminal(let color), .terminalDark(let color):
      return color.opacity(0.42)
    }
  }
}

#Preview {
  ContentView()
}
