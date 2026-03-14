;; title: arena_football_league_registry
;; version: 1.0.0
;; summary: Smart contract for Arena Football League Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-constant CONTRACT-OWNER tx-sender)

(define-map teams
  { team-id: uint }
  {
    name: (string-ascii 100),
    city: (string-ascii 50),
    owner: principal,
    wins: uint,
    losses: uint,
    created-at: uint
  }
)

(define-map players
  { player-id: uint }
  {
    name: (string-ascii 100),
    team-id: uint,
    position: (string-ascii 30),
    number: uint,
    active: bool,
    registered-at: uint
  }
)

(define-map games
  { game-id: uint }
  {
    home-team-id: uint,
    away-team-id: uint,
    home-score: uint,
    away-score: uint,
    played-at: uint,
    completed: bool
  }
)

(define-data-var next-team-id uint u1)
(define-data-var next-player-id uint u1)
(define-data-var next-game-id uint u1)
(define-data-var total-teams uint u0)

(define-public (register-team (name (string-ascii 100)) (city (string-ascii 50)))
  (let ((team-id (var-get next-team-id)))
    (map-set teams
      { team-id: team-id }
      {
        name: name,
        city: city,
        owner: tx-sender,
        wins: u0,
        losses: u0,
        created-at: burn-block-height
      }
    )
    (var-set next-team-id (+ team-id u1))
    (var-set total-teams (+ (var-get total-teams) u1))
    (ok team-id)
  )
)

(define-public (register-player (player-name (string-ascii 100)) (team-id uint) (position (string-ascii 30)) (number uint))
  (let ((player-id (var-get next-player-id)))
    (match (map-get? teams { team-id: team-id })
      team-data
      (begin
        (map-set players
          { player-id: player-id }
          {
            name: player-name,
            team-id: team-id,
            position: position,
            number: number,
            active: true,
            registered-at: burn-block-height
          }
        )
        (var-set next-player-id (+ player-id u1))
        (ok player-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (record-game (home-team-id uint) (away-team-id uint) (home-score uint) (away-score uint))
  (let ((game-id (var-get next-game-id)))
    (match (map-get? teams { team-id: home-team-id })
      home-team
      (match (map-get? teams { team-id: away-team-id })
        away-team
        (begin
          (map-set games
            { game-id: game-id }
            {
              home-team-id: home-team-id,
              away-team-id: away-team-id,
              home-score: home-score,
              away-score: away-score,
              played-at: burn-block-height,
              completed: true
            }
          )
          (var-set next-game-id (+ game-id u1))
          (ok game-id)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-team-record (team-id uint) (wins uint) (losses uint))
  (match (map-get? teams { team-id: team-id })
    team-data
    (if (is-eq (get owner team-data) tx-sender)
      (begin
        (map-set teams
          { team-id: team-id }
          (merge team-data { wins: wins, losses: losses })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (deactivate-player (player-id uint))
  (match (map-get? players { player-id: player-id })
    player-data
    (begin
      (map-set players
        { player-id: player-id }
        (merge player-data { active: false })
      )
      (ok true)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-team (team-id uint))
  (map-get? teams { team-id: team-id })
)

(define-read-only (get-player (player-id uint))
  (map-get? players { player-id: player-id })
)

(define-read-only (get-game (game-id uint))
  (map-get? games { game-id: game-id })
)
