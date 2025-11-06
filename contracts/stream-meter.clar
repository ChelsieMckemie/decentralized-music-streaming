;; title: stream-meter
;; version: 1.0.0
;; summary: Music stream tracking and royalty distribution system
;; description: Tracks music streams, prevents fraud, calculates royalties, and manages payment distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-duration (err u103))
(define-constant err-fraud-detected (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-not-authorized (err u106))
(define-constant err-invalid-track (err u107))

;; Base rate per minute of streaming (in micro-STX)
(define-constant base-rate-per-minute u1000)

;; Minimum time between streams to prevent fraud (in blocks)
(define-constant min-stream-interval u10)

;; Minimum listening duration to count as valid stream (in seconds)
(define-constant min-listen-duration u30)

;; Data Variables
(define-data-var total-streams uint u0)
(define-data-var total-royalties-paid uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps

;; Artist registration
(define-map artists
  principal
  {
    name: (string-ascii 50),
    registered-at: uint,
    total-streams: uint,
    total-earnings: uint,
    active: bool
  }
)

;; Track information
(define-map tracks
  uint ;; track-id
  {
    artist: principal,
    title: (string-ascii 100),
    duration: uint, ;; in seconds
    stream-count: uint,
    royalty-per-minute: uint,
    created-at: uint,
    active: bool
  }
)

;; Track counter
(define-data-var next-track-id uint u1)

;; Stream records
(define-map stream-records
  { listener: principal, track-id: uint, stream-id: uint }
  {
    timestamp: uint,
    duration: uint, ;; actual listening time in seconds
    payment-amount: uint,
    completed: bool
  }
)

;; Stream counter per listener and track
(define-map listener-stream-count
  { listener: principal, track-id: uint }
  uint
)

;; Last stream timestamp for fraud prevention
(define-map last-stream-block
  { listener: principal, track-id: uint }
  uint
)

;; Listening history
(define-map listener-stats
  principal
  {
    total-streams: uint,
    total-time-listened: uint,
    total-paid: uint
  }
)

;; Artist earnings tracking
(define-map pending-withdrawals
  principal
  uint
)

;; Public Functions

;; Register as an artist
(define-public (register-artist (name (string-ascii 50)))
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? artists caller)) err-already-exists)
    (ok (map-set artists caller {
      name: name,
      registered-at: burn-block-height,
      total-streams: u0,
      total-earnings: u0,
      active: true
    }))
  )
)

;; Add a new track
(define-public (add-track (title (string-ascii 100)) (duration uint) (royalty-per-minute uint))
  (let (
    (caller tx-sender)
    (track-id (var-get next-track-id))
    (artist-data (unwrap! (map-get? artists caller) err-not-authorized))
  )
    (asserts! (get active artist-data) err-not-authorized)
    (asserts! (> duration u0) err-invalid-duration)
    (map-set tracks track-id {
      artist: caller,
      title: title,
      duration: duration,
      stream-count: u0,
      royalty-per-minute: royalty-per-minute,
      created-at: burn-block-height,
      active: true
    })
    (var-set next-track-id (+ track-id u1))
    (ok track-id)
  )
)

;; Record a stream
(define-public (record-stream (track-id uint) (listen-duration uint))
  (let (
    (listener tx-sender)
    (track-info (unwrap! (map-get? tracks track-id) err-invalid-track))
    (artist (get artist track-info))
    (last-block (default-to u0 (map-get? last-stream-block { listener: listener, track-id: track-id })))
    (stream-count (default-to u0 (map-get? listener-stream-count { listener: listener, track-id: track-id })))
    (new-stream-id (+ stream-count u1))
  )
    ;; Validations
    (asserts! (get active track-info) err-invalid-track)
    (asserts! (>= listen-duration min-listen-duration) err-invalid-duration)
    (asserts! (<= listen-duration (get duration track-info)) err-invalid-duration)
    (asserts! (>= (- burn-block-height last-block) min-stream-interval) err-fraud-detected)
    
    ;; Calculate payment
    (let (
      (minutes-listened (/ listen-duration u60))
      (royalty-amount (* minutes-listened (get royalty-per-minute track-info)))
      (platform-fee (/ (* royalty-amount (var-get platform-fee-percentage)) u100))
      (artist-payment (- royalty-amount platform-fee))
    )
      ;; Record the stream
      (map-set stream-records
        { listener: listener, track-id: track-id, stream-id: new-stream-id }
        {
          timestamp: burn-block-height,
          duration: listen-duration,
          payment-amount: royalty-amount,
          completed: true
        }
      )
      
      ;; Update counters and timestamps
      (map-set listener-stream-count { listener: listener, track-id: track-id } new-stream-id)
      (map-set last-stream-block { listener: listener, track-id: track-id } burn-block-height)
      
      ;; Update track stats
      (map-set tracks track-id (merge track-info { stream-count: (+ (get stream-count track-info) u1) }))
      
      ;; Update listener stats
      (update-listener-stats listener listen-duration royalty-amount)
      
      ;; Update artist earnings
      (update-artist-earnings artist listen-duration artist-payment)
      
      ;; Update global stats
      (var-set total-streams (+ (var-get total-streams) u1))
      (var-set total-royalties-paid (+ (var-get total-royalties-paid) royalty-amount))
      
      (ok { stream-id: new-stream-id, payment: royalty-amount, artist-receives: artist-payment })
    )
  )
)

;; Withdraw earnings
(define-public (withdraw-earnings)
  (let (
    (artist tx-sender)
    (pending (default-to u0 (map-get? pending-withdrawals artist)))
  )
    (asserts! (> pending u0) err-insufficient-payment)
    (try! (stx-transfer? pending (as-contract tx-sender) artist))
    (map-set pending-withdrawals artist u0)
    (ok pending)
  )
)

;; Toggle track active status
(define-public (toggle-track-status (track-id uint))
  (let (
    (track-info (unwrap! (map-get? tracks track-id) err-not-found))
    (caller tx-sender)
  )
    (asserts! (is-eq caller (get artist track-info)) err-not-authorized)
    (ok (map-set tracks track-id (merge track-info { active: (not (get active track-info)) })))
  )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-duration) ;; Max 20% fee
    (ok (var-set platform-fee-percentage new-fee))
  )
)

;; Read-only Functions

;; Get artist info
(define-read-only (get-artist (artist principal))
  (map-get? artists artist)
)

;; Get track info
(define-read-only (get-track (track-id uint))
  (map-get? tracks track-id)
)

;; Get stream record
(define-read-only (get-stream-record (listener principal) (track-id uint) (stream-id uint))
  (map-get? stream-records { listener: listener, track-id: track-id, stream-id: stream-id })
)

;; Get listener stats
(define-read-only (get-listener-stats (listener principal))
  (map-get? listener-stats listener)
)

;; Get pending withdrawals
(define-read-only (get-pending-withdrawal (artist principal))
  (default-to u0 (map-get? pending-withdrawals artist))
)

;; Get total streams
(define-read-only (get-total-streams)
  (ok (var-get total-streams))
)

;; Get total royalties paid
(define-read-only (get-total-royalties-paid)
  (ok (var-get total-royalties-paid))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

;; Calculate estimated payment for a stream
(define-read-only (calculate-stream-payment (track-id uint) (listen-duration uint))
  (match (map-get? tracks track-id)
    track-info
      (let (
        (minutes-listened (/ listen-duration u60))
        (royalty-amount (* minutes-listened (get royalty-per-minute track-info)))
        (platform-fee (/ (* royalty-amount (var-get platform-fee-percentage)) u100))
        (artist-payment (- royalty-amount platform-fee))
      )
        (ok { total: royalty-amount, artist-receives: artist-payment, platform-fee: platform-fee })
      )
    err-not-found
  )
)

;; Private Functions

;; Update listener statistics
(define-private (update-listener-stats (listener principal) (duration uint) (payment uint))
  (let (
    (current-stats (default-to 
      { total-streams: u0, total-time-listened: u0, total-paid: u0 }
      (map-get? listener-stats listener)
    ))
  )
    (map-set listener-stats listener {
      total-streams: (+ (get total-streams current-stats) u1),
      total-time-listened: (+ (get total-time-listened current-stats) duration),
      total-paid: (+ (get total-paid current-stats) payment)
    })
  )
)

;; Update artist earnings
(define-private (update-artist-earnings (artist principal) (duration uint) (payment uint))
  (let (
    (artist-data (unwrap-panic (map-get? artists artist)))
    (current-pending (default-to u0 (map-get? pending-withdrawals artist)))
  )
    (map-set artists artist (merge artist-data {
      total-streams: (+ (get total-streams artist-data) u1),
      total-earnings: (+ (get total-earnings artist-data) payment)
    }))
    (map-set pending-withdrawals artist (+ current-pending payment))
  )
)

