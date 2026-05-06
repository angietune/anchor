//
//  BlackjackGame.swift
//  Anchor
//

import Foundation
import Combine

class BlackjackGame: ObservableObject {
    @Published var playerHand: [Card] = []
    @Published var dealerHand: [Card] = []
    @Published var gameState: GameState = .betting
    @Published var totalHandsPlayed: Int = 0
    
    private var deck = Deck()
    
    enum GameState: Equatable {
        case betting
        case playing
        case dealerTurn
        case gameOver(result: GameResult)
        
        static func == (lhs: GameState, rhs: GameState) -> Bool {
            switch (lhs, rhs) {
            case (.betting, .betting),
                 (.playing, .playing),
                 (.dealerTurn, .dealerTurn):
                return true
            case (.gameOver, .gameOver):
                return true
            default:
                return false
            }
        }
    }
    
    enum GameResult: Equatable {
        case playerWins
        case dealerWins
        case push
        case playerBlackjack
    }
    
    init() {
        loadStats()
    }
    
    func startNewHand() {
        deck.reset()
        playerHand = []
        dealerHand = []
        
        // Deal initial cards
        playerHand.append(deck.draw()!)
        dealerHand.append(deck.draw()!)
        playerHand.append(deck.draw()!)
        dealerHand.append(deck.draw()!)
        
        // Check for player blackjack
        if calculateHandValue(playerHand) == 21 {
            gameState = .gameOver(result: .playerBlackjack)
            totalHandsPlayed += 1
            saveStats()
        } else {
            gameState = .playing
        }
    }
    
    func hit() {
        guard gameState == .playing else { return }
        
        if let card = deck.draw() {
            playerHand.append(card)
            
            let playerValue = calculateHandValue(playerHand)
            if playerValue > 21 {
                gameState = .gameOver(result: .dealerWins)
                totalHandsPlayed += 1
                saveStats()
            } else if playerValue == 21 {
                stand()
            }
        }
    }
    
    func stand() {
        guard gameState == .playing else { return }
        
        gameState = .dealerTurn
        dealerPlay()
    }
    
    private func dealerPlay() {
        var dealerValue = calculateHandValue(dealerHand)
        
        // Dealer must hit on 16 or less, stand on 17 or more
        while dealerValue < 17 {
            if let card = deck.draw() {
                dealerHand.append(card)
                dealerValue = calculateHandValue(dealerHand)
            } else {
                break
            }
        }
        
        determineWinner()
    }
    
    private func determineWinner() {
        let playerValue = calculateHandValue(playerHand)
        let dealerValue = calculateHandValue(dealerHand)
        
        let result: GameResult
        if dealerValue > 21 {
            result = .playerWins
        } else if playerValue > dealerValue {
            result = .playerWins
        } else if dealerValue > playerValue {
            result = .dealerWins
        } else {
            result = .push
        }
        
        gameState = .gameOver(result: result)
        totalHandsPlayed += 1
        saveStats()
    }
    
    func calculateHandValue(_ hand: [Card]) -> Int {
        var value = 0
        var aces = 0
        
        for card in hand {
            value += card.rank.value
            if card.rank == .ace {
                aces += 1
            }
        }
        
        // Adjust for aces
        while value > 21 && aces > 0 {
            value -= 10
            aces -= 1
        }
        
        return value
    }
    
    func getDealerVisibleValue() -> Int {
        guard !dealerHand.isEmpty else { return 0 }
        
        if case .playing = gameState {
            // Only show first card during player's turn
            return dealerHand[0].rank.value
        } else {
            return calculateHandValue(dealerHand)
        }
    }
    
    private func saveStats() {
        UserDefaults.standard.set(totalHandsPlayed, forKey: "totalHandsPlayed")
    }
    
    private func loadStats() {
        totalHandsPlayed = UserDefaults.standard.integer(forKey: "totalHandsPlayed")
    }
}

