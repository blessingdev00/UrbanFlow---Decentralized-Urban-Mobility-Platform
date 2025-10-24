;; UrbanFlow - Decentralized Urban Mobility Platform
;; A comprehensive blockchain-based transportation platform that tracks commute patterns,
;; rewards sustainable transport choices, and optimizes city mobility

;; Contract constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-insufficient-tokens (err u105))
(define-constant err-route-unavailable (err u106))
(define-constant err-invalid-coordinates (err u107))

;; Token constants
(define-constant token-name "UrbanFlow Mobility Token")
(define-constant token-symbol "UFT")
(define-constant token-decimals u6)
(define-constant token-max-supply u3500000000000) ;; 3.5 million tokens with 6 decimals

;; Reward amounts (in micro-tokens)
(define-constant reward-eco-transport u60000000) ;; 60 UFT
(define-constant reward-route-sharing u40000000) ;; 40 UFT
(define-constant reward-traffic-report u25000000) ;; 25 UFT
(define-constant reward-carpooling u90000000) ;; 90 UFT
(define-constant reward-peak-avoidance u75000000) ;; 75 UFT

;; Data variables
(define-data-var total-supply uint u0)
(define-data-var next-route-id uint u1)
(define-data-var next-trip-id uint u1)
(define-data-var next-report-id uint u1)

;; Token balances
(define-map token-balances principal uint)

;; Transport modes
(define-map transport-modes
  uint
  {
    name: (string-ascii 32),
    eco-score: uint, ;; 1-10 (10 being most eco-friendly)
    carbon-factor: uint, ;; grams CO2 per km
    cost-factor: uint, ;; relative cost factor 1-10
    speed-factor: uint, ;; relative speed 1-10
    verified: bool
  }
)

;; User mobility profiles
(define-map user-profiles
  principal
  {
    username: (string-ascii 32),
    home-zone: (string-ascii 32),
    work-zone: (string-ascii 32),
    preferred-transport: uint, ;; transport mode ID
    total-trips: uint,
    eco-trips: uint,
    carbon-saved-kg: uint,
    distance-traveled-km: uint,
    reputation-score: uint,
    join-date: uint,
    last-activity: uint
  }
)

;; Route registry
(define-map routes
  uint
  {
    creator: principal,
    route-name: (string-ascii 64),
    start-location: (string-ascii 64),
    end-location: (string-ascii 64),
    distance-km: uint,
    estimated-time: uint, ;; minutes
    transport-mode-id: uint,
    difficulty-level: uint, ;; 1-5
    usage-count: uint,
    average-rating: uint,
    active: bool
  }
)

;; Trip records
(define-map trips
  uint
  {
    user: principal,
    route-id: uint,
    transport-mode-id: uint,
    start-time: uint,
    end-time: uint,
    actual-duration: uint, ;; minutes
    distance-km: uint,
    carbon-footprint-g: uint,
    cost: uint,
    passengers: uint, ;; for carpooling
    verified: bool
  }
)

;; Traffic reports
(define-map traffic-reports
  uint
  {
    reporter: principal,
    location: (string-ascii 64),
    report-type: (string-ascii 32), ;; "congestion", "accident", "construction", "clear"
    severity: uint, ;; 1-5
    description: (string-ascii 256),
    timestamp: uint,
    votes: uint,
    verified: bool
  }
)

;; Carpooling offers
(define-map carpool-offers
  uint
  {
    driver: principal,
    route-id: uint,
    departure-time: uint,
    available-seats: uint,
    cost-per-seat: uint,
    passengers: (list 4 principal),
    status: (string-ascii 16), ;; "open", "full", "completed", "cancelled"
    created-date: uint
  }
)

;; Carbon offset tracking
(define-map carbon-offsets
  { user: principal, month: uint }
  {
    baseline-emissions-kg: uint,
    actual-emissions-kg: uint,
    carbon-saved-kg: uint,
    eco-transport-trips: uint,
    offset-percentage: uint,
    reward-earned: uint
  }
)

;; Route reviews
(define-map route-reviews
  { route-id: uint, reviewer: principal }
  {
    rating: uint, ;; 1-5 stars
    review-text: (string-ascii 500),
    safety-rating: uint, ;; 1-5
    convenience-rating: uint, ;; 1-5
    timestamp: uint,
    trip-verified: bool
  }
)

;; Helper function to get or create user profile
(define-private (get-or-create-profile (user principal))
  (match (map-get? user-profiles user)
    profile profile
    {
      username: "",
      home-zone: "",
      work-zone: "",
      preferred-transport: u1,
      total-trips: u0,
      eco-trips: u0,
      carbon-saved-kg: u0,
      distance-traveled-km: u0,
      reputation-score: u100,
      join-date: stacks-block-height,
      last-activity: stacks-block-height
    }
  )
)

;; Token functions
(define-read-only (get-name)
  (ok token-name)
)

(define-read-only (get-symbol)
  (ok token-symbol)
)

(define-read-only (get-decimals)
  (ok token-decimals)
)

(define-read-only (get-balance (user principal))
  (ok (default-to u0 (map-get? token-balances user)))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-private (mint-tokens (recipient principal) (amount uint))
  (let (
    (current-balance (default-to u0 (map-get? token-balances recipient)))
    (new-balance (+ current-balance amount))
    (new-total-supply (+ (var-get total-supply) amount))
  )
    (asserts! (<= new-total-supply token-max-supply) err-invalid-input)
    (map-set token-balances recipient new-balance)
    (var-set total-supply new-total-supply)
    (ok amount)
  )
)

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (let (
    (sender-balance (default-to u0 (map-get? token-balances sender)))
  )
    (asserts! (is-eq tx-sender sender) err-unauthorized)
    (asserts! (>= sender-balance amount) err-insufficient-tokens)
    (try! (mint-tokens recipient amount))
    (map-set token-balances sender (- sender-balance amount))
    (print {action: "transfer", sender: sender, recipient: recipient, amount: amount, memo: memo})
    (ok true)
  )
)

;; Transport mode management
(define-public (add-transport-mode (name (string-ascii 32)) (eco-score uint) (carbon-factor uint) 
                                  (cost-factor uint) (speed-factor uint))
  (let (
    (mode-id (var-get next-route-id))
  )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (and (>= eco-score u1) (<= eco-score u10)) err-invalid-input)
    (asserts! (and (>= cost-factor u1) (<= cost-factor u10)) err-invalid-input)
    (asserts! (and (>= speed-factor u1) (<= speed-factor u10)) err-invalid-input)
    
    (map-set transport-modes mode-id {
      name: name,
      eco-score: eco-score,
      carbon-factor: carbon-factor,
      cost-factor: cost-factor,
      speed-factor: speed-factor,
      verified: false
    })
    
    (var-set next-route-id (+ mode-id u1))
    (print {action: "transport-mode-added", mode-id: mode-id, name: name})
    (ok mode-id)
  )
)

;; Route creation
(define-public (create-route (route-name (string-ascii 64)) (start-location (string-ascii 64))
                            (end-location (string-ascii 64)) (distance-km uint) (estimated-time uint)
                            (transport-mode-id uint) (difficulty-level uint))
  (let (
    (route-id (var-get next-route-id))
    (transport-mode (unwrap! (map-get? transport-modes transport-mode-id) err-not-found))
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (> (len route-name) u0) err-invalid-input)
    (asserts! (> (len start-location) u0) err-invalid-input)
    (asserts! (> (len end-location) u0) err-invalid-input)
    (asserts! (> distance-km u0) err-invalid-input)
    (asserts! (> estimated-time u0) err-invalid-input)
    (asserts! (and (>= difficulty-level u1) (<= difficulty-level u5)) err-invalid-input)
    
    (map-set routes route-id {
      creator: tx-sender,
      route-name: route-name,
      start-location: start-location,
      end-location: end-location,
      distance-km: distance-km,
      estimated-time: estimated-time,
      transport-mode-id: transport-mode-id,
      difficulty-level: difficulty-level,
      usage-count: u0,
      average-rating: u0,
      active: true
    })
    
    ;; Award route sharing reward
    (try! (mint-tokens tx-sender reward-route-sharing))
    
    ;; Update profile
    (map-set user-profiles tx-sender
      (merge profile {
        reputation-score: (+ (get reputation-score profile) u10),
        last-activity: stacks-block-height
      })
    )
    
    (var-set next-route-id (+ route-id u1))
    (print {action: "route-created", route-id: route-id, creator: tx-sender})
    (ok route-id)
  )
)

;; Trip logging
(define-public (log-trip (route-id uint) (transport-mode-id uint) (actual-duration uint)
                        (distance-km uint) (cost uint) (passengers uint))
  (let (
    (route (unwrap! (map-get? routes route-id) err-not-found))
    (transport-mode (unwrap! (map-get? transport-modes transport-mode-id) err-not-found))
    (trip-id (var-get next-trip-id))
    (profile (get-or-create-profile tx-sender))
    (carbon-footprint (* distance-km (get carbon-factor transport-mode)))
  )
    (asserts! (get active route) err-route-unavailable)
    (asserts! (> actual-duration u0) err-invalid-input)
    (asserts! (> distance-km u0) err-invalid-input)
    
    (map-set trips trip-id {
      user: tx-sender,
      route-id: route-id,
      transport-mode-id: transport-mode-id,
      start-time: stacks-block-height,
      end-time: (+ stacks-block-height actual-duration),
      actual-duration: actual-duration,
      distance-km: distance-km,
      carbon-footprint-g: carbon-footprint,
      cost: cost,
      passengers: passengers,
      verified: false
    })
    
    ;; Update route usage
    (map-set routes route-id
      (merge route {usage-count: (+ (get usage-count route) u1)})
    )
    
    ;; Update user profile
    (map-set user-profiles tx-sender
      (merge profile {
        total-trips: (+ (get total-trips profile) u1),
        distance-traveled-km: (+ (get distance-traveled-km profile) distance-km),
        eco-trips: (if (>= (get eco-score transport-mode) u7)
                     (+ (get eco-trips profile) u1)
                     (get eco-trips profile)),
        last-activity: stacks-block-height
      })
    )
    
    ;; Award eco transport reward if eco-friendly
    (if (>= (get eco-score transport-mode) u7)
      (begin
        (try! (mint-tokens tx-sender reward-eco-transport))
        true
      )
      true
    )
    
    ;; Award carpooling bonus
    (if (> passengers u0)
      (begin
        (try! (mint-tokens tx-sender reward-carpooling))
        true
      )
      true
    )
    
    (var-set next-trip-id (+ trip-id u1))
    (print {action: "trip-logged", trip-id: trip-id, user: tx-sender, route-id: route-id})
    (ok trip-id)
  )
)

;; Traffic reporting
(define-public (report-traffic (location (string-ascii 64)) (report-type (string-ascii 32))
                              (severity uint) (description (string-ascii 256)))
  (let (
    (report-id (var-get next-report-id))
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (> (len location) u0) err-invalid-input)
    (asserts! (> (len report-type) u0) err-invalid-input)
    (asserts! (and (>= severity u1) (<= severity u5)) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    
    (map-set traffic-reports report-id {
      reporter: tx-sender,
      location: location,
      report-type: report-type,
      severity: severity,
      description: description,
      timestamp: stacks-block-height,
      votes: u0,
      verified: false
    })
    
    ;; Award traffic reporting reward
    (try! (mint-tokens tx-sender reward-traffic-report))
    
    ;; Update reporter reputation
    (map-set user-profiles tx-sender
      (merge profile {
        reputation-score: (+ (get reputation-score profile) u5),
        last-activity: stacks-block-height
      })
    )
    
    (var-set next-report-id (+ report-id u1))
    (print {action: "traffic-reported", report-id: report-id, reporter: tx-sender, location: location})
    (ok report-id)
  )
)

;; Carpooling system
(define-public (create-carpool-offer (route-id uint) (departure-time uint) (available-seats uint) (cost-per-seat uint))
  (let (
    (route (unwrap! (map-get? routes route-id) err-not-found))
    (offer-id (var-get next-trip-id)) ;; Reuse counter
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (> departure-time stacks-block-height) err-invalid-input)
    (asserts! (and (> available-seats u0) (<= available-seats u4)) err-invalid-input)
    (asserts! (get active route) err-route-unavailable)
    
    (map-set carpool-offers offer-id {
      driver: tx-sender,
      route-id: route-id,
      departure-time: departure-time,
      available-seats: available-seats,
      cost-per-seat: cost-per-seat,
      passengers: (list),
      status: "open",
      created-date: stacks-block-height
    })
    
    ;; Update profile
    (map-set user-profiles tx-sender
      (merge profile {
        reputation-score: (+ (get reputation-score profile) u8),
        last-activity: stacks-block-height
      })
    )
    
    (var-set next-trip-id (+ offer-id u1))
    (print {action: "carpool-offer-created", offer-id: offer-id, driver: tx-sender})
    (ok offer-id)
  )
)

;; Route review system
(define-public (review-route (route-id uint) (rating uint) (review-text (string-ascii 500))
                            (safety-rating uint) (convenience-rating uint))
  (let (
    (route (unwrap! (map-get? routes route-id) err-not-found))
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-input)
    (asserts! (and (>= safety-rating u1) (<= safety-rating u5)) err-invalid-input)
    (asserts! (and (>= convenience-rating u1) (<= convenience-rating u5)) err-invalid-input)
    (asserts! (> (len review-text) u0) err-invalid-input)
    (asserts! (is-none (map-get? route-reviews {route-id: route-id, reviewer: tx-sender})) err-already-exists)
    
    (map-set route-reviews {route-id: route-id, reviewer: tx-sender} {
      rating: rating,
      review-text: review-text,
      safety-rating: safety-rating,
      convenience-rating: convenience-rating,
      timestamp: stacks-block-height,
      trip-verified: true
    })
    
    ;; Small reward for reviewing
    (try! (mint-tokens tx-sender u20000000)) ;; 20 UFT
    
    ;; Update reviewer reputation
    (map-set user-profiles tx-sender
      (merge profile {
        reputation-score: (+ (get reputation-score profile) u3),
        last-activity: stacks-block-height
      })
    )
    
    (print {action: "route-reviewed", route-id: route-id, reviewer: tx-sender, rating: rating})
    (ok true)
  )
)

;; Carbon offset tracking
(define-public (update-carbon-offset (baseline-emissions uint) (actual-emissions uint))
  (let (
    (current-month (/ stacks-block-height u4320)) ;; Monthly periods
    (profile (get-or-create-profile tx-sender))
    (carbon-saved (if (>= baseline-emissions actual-emissions)
                    (- baseline-emissions actual-emissions)
                    u0))
    (offset-percentage (if (> baseline-emissions u0)
                        (/ (* carbon-saved u100) baseline-emissions)
                        u0))
  )
    (asserts! (> baseline-emissions u0) err-invalid-input)
    
    (map-set carbon-offsets {user: tx-sender, month: current-month} {
      baseline-emissions-kg: baseline-emissions,
      actual-emissions-kg: actual-emissions,
      carbon-saved-kg: carbon-saved,
      eco-transport-trips: (get eco-trips profile),
      offset-percentage: offset-percentage,
      reward-earned: u0
    })
    
    ;; Award significant reduction bonus
    (if (>= offset-percentage u20) ;; 20% or more reduction
      (begin
        (try! (mint-tokens tx-sender reward-peak-avoidance))
        true
      )
      true
    )
    
    ;; Update profile
    (map-set user-profiles tx-sender
      (merge profile {
        carbon-saved-kg: (+ (get carbon-saved-kg profile) carbon-saved),
        last-activity: stacks-block-height
      })
    )
    
    (print {action: "carbon-offset-updated", user: tx-sender, carbon-saved: carbon-saved})
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

(define-read-only (get-transport-mode (mode-id uint))
  (map-get? transport-modes mode-id)
)

(define-read-only (get-route (route-id uint))
  (map-get? routes route-id)
)

(define-read-only (get-trip (trip-id uint))
  (map-get? trips trip-id)
)

(define-read-only (get-traffic-report (report-id uint))
  (map-get? traffic-reports report-id)
)

(define-read-only (get-carpool-offer (offer-id uint))
  (map-get? carpool-offers offer-id)
)

(define-read-only (get-carbon-offset (user principal) (month uint))
  (map-get? carbon-offsets {user: user, month: month})
)

(define-read-only (get-route-review (route-id uint) (reviewer principal))
  (map-get? route-reviews {route-id: route-id, reviewer: reviewer})
)

;; Admin functions
(define-public (verify-transport-mode (mode-id uint))
  (let (
    (transport-mode (unwrap! (map-get? transport-modes mode-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set transport-modes mode-id (merge transport-mode {verified: true}))
    (print {action: "transport-mode-verified", mode-id: mode-id})
    (ok true)
  )
)

(define-public (update-username (new-username (string-ascii 32)))
  (let (
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (> (len new-username) u0) err-invalid-input)
    (map-set user-profiles tx-sender (merge profile {username: new-username}))
    (print {action: "username-updated", user: tx-sender, username: new-username})
    (ok true)
  )
)

(define-public (update-zones (home-zone (string-ascii 32)) (work-zone (string-ascii 32)))
  (let (
    (profile (get-or-create-profile tx-sender))
  )
    (asserts! (> (len home-zone) u0) err-invalid-input)
    (asserts! (> (len work-zone) u0) err-invalid-input)
    (map-set user-profiles tx-sender 
      (merge profile {
        home-zone: home-zone,
        work-zone: work-zone
      })
    )
    (print {action: "zones-updated", user: tx-sender})
    (ok true)
  )
)