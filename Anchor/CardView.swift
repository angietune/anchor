//
//  CardView.swift
//  Anchor
//

import SwiftUI

enum CardSkin: String, CaseIterable, Identifiable {
  case classic
  case terminalRed
  case realistic

  var id: String { rawValue }

  static var allCases: [CardSkin] {
    [.realistic, .classic, .terminalRed]
  }

  var displayName: String {
    switch self {
    case .classic:
      return "Terminal Green"
    case .terminalRed:
      return "Terminal Red"
    case .realistic:
      return "Table"
    }
  }

  var isTerminal: Bool {
    switch self {
    case .classic, .terminalRed:
      return true
    case .realistic:
      return false
    }
  }

  var terminalColor: Color {
    switch self {
    case .classic:
      return Color(red: 0.49, green: 1.0, blue: 0.39)
    case .terminalRed:
      return Color(red: 1.0, green: 0.24, blue: 0.18)
    case .realistic:
      return .white
    }
  }
}

struct CardView: View {
  let card: Card
  let isHidden: Bool
  let skin: CardSkin

  init(card: Card, isHidden: Bool = false, skin: CardSkin) {
    self.card = card
    self.isHidden = isHidden
    self.skin = skin
  }

  var body: some View {
    if skin.isTerminal {
      TerminalCardView(card: card, isHidden: isHidden, phosphor: skin.terminalColor)
    } else {
      realisticCard
    }
  }

  private var realisticCard: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 10, style: .continuous)
        .fill(cardFill)
        .overlay(cardBorder)
        .shadow(color: .black.opacity(skin == .realistic ? 0.28 : 0.12), radius: 8, x: 0, y: 5)

      if isHidden {
        CardBackView(skin: skin)
          .padding(7)
      } else {
        CardFaceView(card: card, skin: skin)
          .padding(8)
      }
    }
    .frame(width: 76, height: 112)
    .rotation3DEffect(.degrees(isHidden ? 0 : 1.5), axis: (x: 0, y: 1, z: 0))
    .transition(
      .asymmetric(
        insertion: .scale(scale: 0.88).combined(with: .opacity),
        removal: .opacity
      ))
  }

  private var cardFill: Color {
    isHidden ? Color(red: 0.96, green: 0.96, blue: 0.93) : .white
  }

  private var cardBorder: some View {
    RoundedRectangle(cornerRadius: 10, style: .continuous)
      .strokeBorder(Color.black.opacity(skin == .realistic ? 0.12 : 0.18), lineWidth: 1)
  }
}

private struct TerminalCardView: View {
  let card: Card
  let isHidden: Bool
  let phosphor: Color

  var body: some View {
    ZStack {
      Text(isHidden ? "??" : "\(card.rank.value)")
        .font(.system(size: 32, weight: .bold, design: .monospaced))
        .foregroundStyle(phosphor)
        .shadow(color: phosphor.opacity(0.55), radius: 4)
        .minimumScaleFactor(0.7)
    }
    .frame(width: 76, height: 112)
    .transition(
      .asymmetric(
        insertion: .move(edge: .top).combined(with: .opacity),
        removal: .opacity
      ))
  }
}

private struct CardFaceView: View {
  let card: Card
  let skin: CardSkin

  var body: some View {
    VStack(spacing: 0) {
      corner(alignment: .topLeading)

      Spacer(minLength: 4)

      Text(card.suit.rawValue)
        .font(.system(size: skin == .realistic ? 28 : 24))
        .foregroundStyle(cardColor)

      Spacer(minLength: 4)

      corner(alignment: .bottomTrailing)
        .rotationEffect(.degrees(180))
    }
  }

  private func corner(alignment: Alignment) -> some View {
    VStack(spacing: -2) {
      Text(card.rank.rawValue)
        .font(.system(size: 22, weight: .bold, design: .rounded))
      Text(card.suit.rawValue)
        .font(.system(size: 15))
    }
    .foregroundStyle(cardColor)
    .frame(maxWidth: .infinity, alignment: alignment)
  }

  private var cardColor: Color {
    card.suit.color == "red"
      ? Color(red: 0.82, green: 0.08, blue: 0.08) : Color(red: 0.07, green: 0.08, blue: 0.09)
  }
}

private struct CardBackView: View {
  let skin: CardSkin

  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 7, style: .continuous)
        .fill(backGradient)

      RoundedRectangle(cornerRadius: 5, style: .continuous)
        .strokeBorder(Color.white.opacity(0.55), lineWidth: 1.5)
        .padding(5)

      VStack(spacing: 3) {
        ForEach(0..<7, id: \.self) { row in
          HStack(spacing: 3) {
            ForEach(0..<4, id: \.self) { column in
              Diamond()
                .fill(
                  (row + column).isMultiple(of: 2)
                    ? Color.white.opacity(0.72) : Color.white.opacity(0.36)
                )
                .frame(width: 6, height: 6)
            }
          }
        }
      }
    }
  }

  private var backGradient: LinearGradient {
    switch skin {
    case .classic, .terminalRed:
      return LinearGradient(
        colors: [
          Color(red: 0.32, green: 0.34, blue: 0.38),
          Color(red: 0.18, green: 0.19, blue: 0.23),
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
    case .realistic:
      return LinearGradient(
        colors: [
          Color(red: 0.18, green: 0.37, blue: 0.62),
          Color(red: 0.08, green: 0.18, blue: 0.34),
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
  }
}

private struct Diamond: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: rect.midX, y: rect.minY))
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
    path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
    path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
    path.closeSubpath()
    return path
  }
}
