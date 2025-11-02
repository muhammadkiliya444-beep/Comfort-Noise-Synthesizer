;; Workspace Acoustics Profiler Contract
;; Models your environment to tune sonic textures

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var profile-counter uint u0)
(define-data-var total-recommendations uint u0)

;; Data Maps
;; Store acoustic profiles for each user
(define-map acoustic-profiles
  { user: principal }
  {
    profile-id: uint,
    room-size: uint,
    ambient-noise-level: uint,
    preferred-frequency: uint,
    materials-rating: uint,
    echo-level: uint,
    created-at: uint,
    last-updated: uint
  }
)

;; Store user preferences for sound textures
(define-map user-preferences
  { user: principal }
  {
    cafe-preference: uint,
    rain-preference: uint,
    train-preference: uint,
    white-noise-preference: uint,
    nature-preference: uint,
    bass-boost: bool,
    treble-boost: bool,
    enable-adaptive: bool
  }
)

;; Store recommendations based on profiles
(define-map recommendations
  { profile-id: uint }
  {
    user: principal,
    texture-type: (string-ascii 50),
    intensity-level: uint,
    frequency-range: uint,
    duration-optimal: uint,
    confidence-score: uint,
    generated-at: uint
  }
)

;; Store environment analysis results
(define-map environment-analysis
  { user: principal, session-id: uint }
  {
    acoustic-quality: uint,
    noise-floor: uint,
    reverberation-time: uint,
    frequency-response: uint,
    analyzed-at: uint
  }
)

;; Session tracking
(define-map user-sessions
  { user: principal }
  { session-count: uint, last-session: uint }
)

;; Public Functions

;; Create a new acoustic profile for a user
(define-public (create-profile (room-size uint) (ambient-noise-level uint) 
                                (preferred-frequency uint) (materials-rating uint) 
                                (echo-level uint))
  (let
    (
      (user tx-sender)
      (new-profile-id (+ (var-get profile-counter) u1))
      (current-time stacks-block-height)
    )
    (asserts! (is-none (map-get? acoustic-profiles { user: user })) err-already-exists)
    (asserts! (and (> room-size u0) (<= room-size u1000)) err-invalid-input)
    (asserts! (and (>= ambient-noise-level u0) (<= ambient-noise-level u100)) err-invalid-input)
    (asserts! (and (>= preferred-frequency u20) (<= preferred-frequency u20000)) err-invalid-input)
    
    (map-set acoustic-profiles
      { user: user }
      {
        profile-id: new-profile-id,
        room-size: room-size,
        ambient-noise-level: ambient-noise-level,
        preferred-frequency: preferred-frequency,
        materials-rating: materials-rating,
        echo-level: echo-level,
        created-at: current-time,
        last-updated: current-time
      }
    )
    
    (var-set profile-counter new-profile-id)
    (ok new-profile-id)
  )
)

;; Update existing environment characteristics
(define-public (update-environment (room-size uint) (ambient-noise-level uint) 
                                   (preferred-frequency uint) (materials-rating uint) 
                                   (echo-level uint))
  (let
    (
      (user tx-sender)
      (existing-profile (unwrap! (map-get? acoustic-profiles { user: user }) err-not-found))
      (current-time stacks-block-height)
    )
    (asserts! (and (> room-size u0) (<= room-size u1000)) err-invalid-input)
    (asserts! (and (>= ambient-noise-level u0) (<= ambient-noise-level u100)) err-invalid-input)
    (asserts! (and (>= preferred-frequency u20) (<= preferred-frequency u20000)) err-invalid-input)
    
    (map-set acoustic-profiles
      { user: user }
      (merge existing-profile {
        room-size: room-size,
        ambient-noise-level: ambient-noise-level,
        preferred-frequency: preferred-frequency,
        materials-rating: materials-rating,
        echo-level: echo-level,
        last-updated: current-time
      })
    )
    (ok true)
  )
)

;; Store user preferences for sound textures
(define-public (store-preferences (cafe uint) (rain uint) (train uint) 
                                  (white-noise uint) (nature uint)
                                  (bass-boost bool) (treble-boost bool) 
                                  (enable-adaptive bool))
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-some (map-get? acoustic-profiles { user: user })) err-not-found)
    (asserts! (and (<= cafe u100) (<= rain u100) (<= train u100) 
                   (<= white-noise u100) (<= nature u100)) err-invalid-input)
    
    (map-set user-preferences
      { user: user }
      {
        cafe-preference: cafe,
        rain-preference: rain,
        train-preference: train,
        white-noise-preference: white-noise,
        nature-preference: nature,
        bass-boost: bass-boost,
        treble-boost: treble-boost,
        enable-adaptive: enable-adaptive
      }
    )
    (ok true)
  )
)

;; Generate recommendations based on profile
(define-public (generate-recommendation (texture-type (string-ascii 50)) 
                                       (intensity-level uint) (frequency-range uint) 
                                       (duration-optimal uint) (confidence-score uint))
  (let
    (
      (user tx-sender)
      (profile (unwrap! (map-get? acoustic-profiles { user: user }) err-not-found))
      (profile-id (get profile-id profile))
      (current-time stacks-block-height)
    )
    (asserts! (and (> intensity-level u0) (<= intensity-level u100)) err-invalid-input)
    (asserts! (and (> confidence-score u0) (<= confidence-score u100)) err-invalid-input)
    
    (map-set recommendations
      { profile-id: profile-id }
      {
        user: user,
        texture-type: texture-type,
        intensity-level: intensity-level,
        frequency-range: frequency-range,
        duration-optimal: duration-optimal,
        confidence-score: confidence-score,
        generated-at: current-time
      }
    )
    
    (var-set total-recommendations (+ (var-get total-recommendations) u1))
    (ok profile-id)
  )
)

;; Record environment analysis
(define-public (record-analysis (session-id uint) (acoustic-quality uint) 
                                (noise-floor uint) (reverberation-time uint) 
                                (frequency-response uint))
  (let
    (
      (user tx-sender)
      (current-time stacks-block-height)
    )
    (asserts! (is-some (map-get? acoustic-profiles { user: user })) err-not-found)
    (asserts! (and (<= acoustic-quality u100) (<= noise-floor u100) 
                   (<= frequency-response u100)) err-invalid-input)
    
    (map-set environment-analysis
      { user: user, session-id: session-id }
      {
        acoustic-quality: acoustic-quality,
        noise-floor: noise-floor,
        reverberation-time: reverberation-time,
        frequency-response: frequency-response,
        analyzed-at: current-time
      }
    )
    
    ;; Update session tracking
    (match (map-get? user-sessions { user: user })
      existing-sessions
        (map-set user-sessions
          { user: user }
          {
            session-count: (+ (get session-count existing-sessions) u1),
            last-session: current-time
          }
        )
      (map-set user-sessions
        { user: user }
        { session-count: u1, last-session: current-time }
      )
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get user's acoustic profile
(define-read-only (get-profile (user principal))
  (ok (map-get? acoustic-profiles { user: user }))
)

;; Get user preferences
(define-read-only (get-preferences (user principal))
  (ok (map-get? user-preferences { user: user }))
)

;; Get recommendation by profile ID
(define-read-only (get-recommendation (profile-id uint))
  (ok (map-get? recommendations { profile-id: profile-id }))
)

;; Get environment analysis
(define-read-only (get-analysis (user principal) (session-id uint))
  (ok (map-get? environment-analysis { user: user, session-id: session-id }))
)

;; Get session information
(define-read-only (get-sessions (user principal))
  (ok (map-get? user-sessions { user: user }))
)

;; Get total profile count
(define-read-only (get-profile-count)
  (ok (var-get profile-counter))
)

;; Get total recommendations generated
(define-read-only (get-total-recommendations)
  (ok (var-get total-recommendations))
)

;; Check if user has profile
(define-read-only (has-profile (user principal))
  (ok (is-some (map-get? acoustic-profiles { user: user })))
)

;; title: workspace-acoustics-profiler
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

