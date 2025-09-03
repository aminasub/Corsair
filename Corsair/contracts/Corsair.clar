;; Corsair Smart Contract
;; A maritime treasure management system for pirate crews

;; Constants
(define-constant CAPTAIN tx-sender)
(define-constant ERR-CAPTAIN-ONLY (err u400))
(define-constant ERR-NOT-CREW (err u401))
(define-constant ERR-INSUFFICIENT-DOUBLOONS (err u402))
(define-constant ERR-INVALID-LOOT (err u403))
(define-constant ERR-RAID-NOT-FOUND (err u404))
(define-constant ERR-RAID-COMPLETED (err u405))
(define-constant ERR-PARLEY-ENDED (err u406))
(define-constant ERR-ALREADY-VOTED (err u407))
(define-constant ERR-RAID-NOT-APPROVED (err u408))

;; Data Variables
(define-data-var treasure-vault uint u0)
(define-data-var raid-logbook uint u0)
(define-data-var crew-consensus uint u3)

;; Data Maps
(define-map pirate-crew principal bool)
(define-map crew-shares principal uint)
(define-map treasure-raids 
  uint 
  {
    quartermaster: principal,
    target: principal,
    loot-amount: uint,
    raid-plan: (string-ascii 256),
    aye-votes: uint,
    nay-votes: uint,
    completed: bool,
    planned-at: uint,
    parley-deadline: uint
  }
)
(define-map crew-votes {raid-id: uint, pirate: principal} bool)

;; Private Functions
(define-private (is-crew-mate (pirate principal))
  (default-to false (map-get? pirate-crew pirate))
)

(define-private (has-cast-vote (raid-id uint) (pirate principal))
  (is-some (map-get? crew-votes {raid-id: raid-id, pirate: pirate}))
)

;; Public Functions

;; Establish pirate ship
(define-public (hoist-the-colors)
  (begin
    (asserts! (is-eq tx-sender CAPTAIN) ERR-CAPTAIN-ONLY)
    (map-set pirate-crew CAPTAIN true)
    (ok true)
  )
)

;; Recruit new crew member
(define-public (recruit-pirate (new-mate principal))
  (begin
    (asserts! (is-eq tx-sender CAPTAIN) ERR-CAPTAIN-ONLY)
    (map-set pirate-crew new-mate true)
    (ok true)
  )
)

;; Maroon crew member
(define-public (maroon-pirate (crew-mate principal))
  (begin
    (asserts! (is-eq tx-sender CAPTAIN) ERR-CAPTAIN-ONLY)
    (asserts! (not (is-eq crew-mate CAPTAIN)) ERR-CAPTAIN-ONLY)
    (map-delete pirate-crew crew-mate)
    (ok true)
  )
)

;; Add treasure to vault
(define-public (stash-treasure (treasure-amount uint))
  (let ((current-share (default-to u0 (map-get? crew-shares tx-sender))))
    (asserts! (> treasure-amount u0) ERR-INVALID-LOOT)
    (try! (stx-transfer? treasure-amount tx-sender (as-contract tx-sender)))
    (map-set crew-shares tx-sender (+ current-share treasure-amount))
    (var-set treasure-vault (+ (var-get treasure-vault) treasure-amount))
    (ok treasure-amount)
  )
)

;; Plan treasure raid
(define-public (plan-raid (target principal) (loot-amount uint) (raid-plan (string-ascii 256)))
  (let ((raid-id (+ (var-get raid-logbook) u1))
        (current-tide stacks-block-height))
    (asserts! (is-crew-mate tx-sender) ERR-NOT-CREW)
    (asserts! (> loot-amount u0) ERR-INVALID-LOOT)
    (asserts! (<= loot-amount (var-get treasure-vault)) ERR-INSUFFICIENT-DOUBLOONS)
    
    (map-set treasure-raids raid-id {
      quartermaster: tx-sender,
      target: target,
      loot-amount: loot-amount,
      raid-plan: raid-plan,
      aye-votes: u0,
      nay-votes: u0,
      completed: false,
      planned-at: current-tide,
      parley-deadline: (+ current-tide u144)
    })
    
    (var-set raid-logbook raid-id)
    (ok raid-id)
  )
)

;; Vote on raid proposal during parley
(define-public (cast-vote (raid-id uint) (vote-aye bool))
  (let ((raid (unwrap! (map-get? treasure-raids raid-id) ERR-RAID-NOT-FOUND)))
    (asserts! (is-crew-mate tx-sender) ERR-NOT-CREW)
    (asserts! (<= stacks-block-height (get parley-deadline raid)) ERR-PARLEY-ENDED)
    (asserts! (not (has-cast-vote raid-id tx-sender)) ERR-ALREADY-VOTED)
    
    (map-set crew-votes {raid-id: raid-id, pirate: tx-sender} true)
    
    (if vote-aye
      (map-set treasure-raids raid-id (merge raid {aye-votes: (+ (get aye-votes raid) u1)}))
      (map-set treasure-raids raid-id (merge raid {nay-votes: (+ (get nay-votes raid) u1)}))
    )
    
    (ok true)
  )
)

;; Execute approved raid
(define-public (execute-raid (raid-id uint))
  (let ((raid (unwrap! (map-get? treasure-raids raid-id) ERR-RAID-NOT-FOUND)))
    (asserts! (is-crew-mate tx-sender) ERR-NOT-CREW)
    (asserts! (not (get completed raid)) ERR-RAID-COMPLETED)
    (asserts! (>= (get aye-votes raid) (var-get crew-consensus)) ERR-RAID-NOT-APPROVED)
    (asserts! (> (get aye-votes raid) (get nay-votes raid)) ERR-RAID-NOT-APPROVED)
    
    (try! (as-contract (stx-transfer? (get loot-amount raid) tx-sender (get target raid))))
    
    (map-set treasure-raids raid-id (merge raid {completed: true}))
    (var-set treasure-vault (- (var-get treasure-vault) (get loot-amount raid)))
    
    (ok true)
  )
)

;; Captain's emergency plunder
(define-public (emergency-plunder (plunder-amount uint) (safe-harbor principal))
  (begin
    (asserts! (is-eq tx-sender CAPTAIN) ERR-CAPTAIN-ONLY)
    (asserts! (<= plunder-amount (var-get treasure-vault)) ERR-INSUFFICIENT-DOUBLOONS)
    
    (try! (as-contract (stx-transfer? plunder-amount tx-sender safe-harbor)))
    (var-set treasure-vault (- (var-get treasure-vault) plunder-amount))
    
    (ok true)
  )
)

;; Set crew consensus requirement
(define-public (set-crew-consensus (new-consensus uint))
  (begin
    (asserts! (is-eq tx-sender CAPTAIN) ERR-CAPTAIN-ONLY)
    (var-set crew-consensus new-consensus)
    (ok true)
  )
)

;; Read-only functions

;; Check treasure vault
(define-read-only (get-treasure-vault)
  (var-get treasure-vault)
)

;; Get crew member's share
(define-read-only (get-crew-share (pirate principal))
  (default-to u0 (map-get? crew-shares pirate))
)

;; Check crew membership
(define-read-only (is-crew-member (pirate principal))
  (is-crew-mate pirate)
)

;; Get raid details
(define-read-only (get-raid-details (raid-id uint))
  (map-get? treasure-raids raid-id)
)

;; Get current raid logbook entry
(define-read-only (get-raid-logbook)
  (var-get raid-logbook)
)

;; Get crew consensus requirement
(define-read-only (get-crew-consensus)
  (var-get crew-consensus)
)

;; Check voting record
(define-read-only (get-vote-record (raid-id uint) (pirate principal))
  (map-get? crew-votes {raid-id: raid-id, pirate: pirate})
)