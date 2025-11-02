;; Serotonin-Safe Noise Mixer Contract
;; Blends cafe, rain, and train sounds without fatigue

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-ratio (err u205))

;; Maximum values for safety
(define-constant max-intensity u100)
(define-constant max-duration u10000)
(define-constant max-ratio u100)

;; Data Variables
(define-data-var mix-counter uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-blends-created uint u0)

;; Data Maps

;; Store sound mix configurations
(define-map sound-mixes
  { mix-id: uint }
  {
    creator: principal,
    cafe-ratio: uint,
    rain-ratio: uint,
    train-ratio: uint,
    white-noise-ratio: uint,
    nature-ratio: uint,
    overall-volume: uint,
    anti-fatigue-enabled: bool,
    created-at: uint,
    last-used: uint,
    usage-count: uint
  }
)

;; Store user's personal mixes
(define-map user-mixes
  { user: principal }
  {
    active-mix-id: uint,
    favorite-mix-id: uint,
    total-mixes: uint,
    preferred-intensity: uint
  }
)

;; Track mixing sessions
(define-map mixing-sessions
  { user: principal, session-id: uint }
  {
    mix-id: uint,
    duration: uint,
    effectiveness-rating: uint,
    fatigue-level: uint,
    started-at: uint,
    ended-at: uint,
    notes: (string-ascii 200)
  }
)

;; Store optimal mix recommendations
(define-map optimal-mixes
  { user: principal }
  {
    morning-mix-id: uint,
    afternoon-mix-id: uint,
    evening-mix-id: uint,
    focus-mix-id: uint,
    relax-mix-id: uint,
    last-updated: uint
  }
)

;; Anti-fatigue settings per user
(define-map fatigue-settings
  { user: principal }
  {
    max-session-duration: uint,
    break-interval: uint,
    auto-adjust-volume: bool,
    frequency-rotation: bool,
    gentle-transitions: bool,
    adaptation-speed: uint
  }
)

;; Usage statistics
(define-map mix-statistics
  { mix-id: uint }
  {
    total-uses: uint,
    avg-duration: uint,
    avg-effectiveness: uint,
    total-users: uint,
    last-used-at: uint
  }
)

;; Public Functions

;; Create a new sound mix
(define-public (create-mix (cafe-ratio uint) (rain-ratio uint) (train-ratio uint)
                           (white-noise-ratio uint) (nature-ratio uint)
                           (overall-volume uint) (anti-fatigue-enabled bool))
  (let
    (
      (user tx-sender)
      (new-mix-id (+ (var-get mix-counter) u1))
      (current-time stacks-block-height)
      (total-ratio (+ (+ (+ (+ cafe-ratio rain-ratio) train-ratio) white-noise-ratio) nature-ratio))
    )
    ;; Validate ratios sum to 100 or less
    (asserts! (<= total-ratio u100) err-invalid-ratio)
    (asserts! (and (<= cafe-ratio max-ratio) (<= rain-ratio max-ratio) 
                   (<= train-ratio max-ratio) (<= white-noise-ratio max-ratio)
                   (<= nature-ratio max-ratio)) err-invalid-input)
    (asserts! (<= overall-volume max-intensity) err-invalid-input)
    
    (map-set sound-mixes
      { mix-id: new-mix-id }
      {
        creator: user,
        cafe-ratio: cafe-ratio,
        rain-ratio: rain-ratio,
        train-ratio: train-ratio,
        white-noise-ratio: white-noise-ratio,
        nature-ratio: nature-ratio,
        overall-volume: overall-volume,
        anti-fatigue-enabled: anti-fatigue-enabled,
        created-at: current-time,
        last-used: current-time,
        usage-count: u0
      }
    )
    
    ;; Update user mixes record
    (match (map-get? user-mixes { user: user })
      existing-record
        (map-set user-mixes
          { user: user }
          (merge existing-record { 
            active-mix-id: new-mix-id,
            total-mixes: (+ (get total-mixes existing-record) u1)
          })
        )
      (map-set user-mixes
        { user: user }
        {
          active-mix-id: new-mix-id,
          favorite-mix-id: new-mix-id,
          total-mixes: u1,
          preferred-intensity: overall-volume
        }
      )
    )
    
    (var-set mix-counter new-mix-id)
    (var-set total-blends-created (+ (var-get total-blends-created) u1))
    (ok new-mix-id)
  )
)

;; Adjust mixing ratios for existing mix
(define-public (adjust-ratios (mix-id uint) (cafe-ratio uint) (rain-ratio uint) 
                               (train-ratio uint) (white-noise-ratio uint) 
                               (nature-ratio uint) (overall-volume uint))
  (let
    (
      (user tx-sender)
      (existing-mix (unwrap! (map-get? sound-mixes { mix-id: mix-id }) err-not-found))
      (total-ratio (+ (+ (+ (+ cafe-ratio rain-ratio) train-ratio) white-noise-ratio) nature-ratio))
    )
    ;; Verify ownership
    (asserts! (is-eq (get creator existing-mix) user) err-unauthorized)
    ;; Validate ratios
    (asserts! (<= total-ratio u100) err-invalid-ratio)
    (asserts! (<= overall-volume max-intensity) err-invalid-input)
    
    (map-set sound-mixes
      { mix-id: mix-id }
      (merge existing-mix {
        cafe-ratio: cafe-ratio,
        rain-ratio: rain-ratio,
        train-ratio: train-ratio,
        white-noise-ratio: white-noise-ratio,
        nature-ratio: nature-ratio,
        overall-volume: overall-volume
      })
    )
    (ok true)
  )
)

;; Track a mixing session
(define-public (track-session (session-id uint) (mix-id uint) (duration uint)
                              (effectiveness-rating uint) (fatigue-level uint)
                              (notes (string-ascii 200)))
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
      (mix (unwrap! (map-get? sound-mixes { mix-id: mix-id }) err-not-found))
    )
    (asserts! (and (<= effectiveness-rating u100) (<= fatigue-level u100)) err-invalid-input)
    (asserts! (<= duration max-duration) err-invalid-input)
    
    (map-set mixing-sessions
      { user: user, session-id: session-id }
      {
        mix-id: mix-id,
        duration: duration,
        effectiveness-rating: effectiveness-rating,
        fatigue-level: fatigue-level,
        started-at: (- current-time duration),
        ended-at: current-time,
        notes: notes
      }
    )
    
    ;; Update mix usage statistics
    (map-set sound-mixes
      { mix-id: mix-id }
      (merge mix {
        last-used: current-time,
        usage-count: (+ (get usage-count mix) u1)
      })
    )
    
    ;; Update global statistics
    (match (map-get? mix-statistics { mix-id: mix-id })
      existing-stats
        (map-set mix-statistics
          { mix-id: mix-id }
          {
            total-uses: (+ (get total-uses existing-stats) u1),
            avg-duration: (/ (+ (* (get avg-duration existing-stats) 
                                   (get total-uses existing-stats)) duration)
                             (+ (get total-uses existing-stats) u1)),
            avg-effectiveness: (/ (+ (* (get avg-effectiveness existing-stats) 
                                       (get total-uses existing-stats)) effectiveness-rating)
                                  (+ (get total-uses existing-stats) u1)),
            total-users: (get total-users existing-stats),
            last-used-at: current-time
          }
        )
      (map-set mix-statistics
        { mix-id: mix-id }
        {
          total-uses: u1,
          avg-duration: duration,
          avg-effectiveness: effectiveness-rating,
          total-users: u1,
          last-used-at: current-time
        }
      )
    )
    
    (var-set total-sessions (+ (var-get total-sessions) u1))
    (ok true)
  )
)

;; Set optimal mixes for different times/modes
(define-public (set-optimal-mixes (morning-mix uint) (afternoon-mix uint) 
                                  (evening-mix uint) (focus-mix uint) 
                                  (relax-mix uint))
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
    )
    ;; Verify all mixes exist
    (asserts! (is-some (map-get? sound-mixes { mix-id: morning-mix })) err-not-found)
    (asserts! (is-some (map-get? sound-mixes { mix-id: afternoon-mix })) err-not-found)
    (asserts! (is-some (map-get? sound-mixes { mix-id: evening-mix })) err-not-found)
    (asserts! (is-some (map-get? sound-mixes { mix-id: focus-mix })) err-not-found)
    (asserts! (is-some (map-get? sound-mixes { mix-id: relax-mix })) err-not-found)
    
    (map-set optimal-mixes
      { user: user }
      {
        morning-mix-id: morning-mix,
        afternoon-mix-id: afternoon-mix,
        evening-mix-id: evening-mix,
        focus-mix-id: focus-mix,
        relax-mix-id: relax-mix,
        last-updated: current-time
      }
    )
    (ok true)
  )
)

;; Configure anti-fatigue settings
(define-public (configure-fatigue-settings (max-session-duration uint) (break-interval uint)
                                           (auto-adjust-volume bool) (frequency-rotation bool)
                                           (gentle-transitions bool) (adaptation-speed uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (and (> max-session-duration u0) (<= max-session-duration max-duration)) err-invalid-input)
    (asserts! (and (> break-interval u0) (<= break-interval max-duration)) err-invalid-input)
    (asserts! (<= adaptation-speed u100) err-invalid-input)
    
    (map-set fatigue-settings
      { user: user }
      {
        max-session-duration: max-session-duration,
        break-interval: break-interval,
        auto-adjust-volume: auto-adjust-volume,
        frequency-rotation: frequency-rotation,
        gentle-transitions: gentle-transitions,
        adaptation-speed: adaptation-speed
      }
    )
    (ok true)
  )
)

;; Set favorite mix
(define-public (set-favorite-mix (mix-id uint))
  (let
    (
      (user tx-sender)
      (mix (unwrap! (map-get? sound-mixes { mix-id: mix-id }) err-not-found))
      (user-record (unwrap! (map-get? user-mixes { user: user }) err-not-found))
    )
    (map-set user-mixes
      { user: user }
      (merge user-record { favorite-mix-id: mix-id })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get mix details
(define-read-only (get-mix (mix-id uint))
  (ok (map-get? sound-mixes { mix-id: mix-id }))
)

;; Get user mixes info
(define-read-only (get-user-mixes (user principal))
  (ok (map-get? user-mixes { user: user }))
)

;; Get session details
(define-read-only (get-session (user principal) (session-id uint))
  (ok (map-get? mixing-sessions { user: user, session-id: session-id }))
)

;; Get optimal mixes
(define-read-only (get-optimal-mixes (user principal))
  (ok (map-get? optimal-mixes { user: user }))
)

;; Get fatigue settings
(define-read-only (get-fatigue-settings (user principal))
  (ok (map-get? fatigue-settings { user: user }))
)

;; Get mix statistics
(define-read-only (get-mix-stats (mix-id uint))
  (ok (map-get? mix-statistics { mix-id: mix-id }))
)

;; Get total mixes created
(define-read-only (get-total-mixes)
  (ok (var-get mix-counter))
)

;; Get total sessions tracked
(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

;; Get total blends created
(define-read-only (get-total-blends)
  (ok (var-get total-blends-created))
)

;; title: serotonin-safe-noise-mixer
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

