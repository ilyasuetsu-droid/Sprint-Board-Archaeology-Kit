;; Acceptance Criteria Decoder Ring
;; Translates 'TBD' into 'not it' across squads

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-already-resolved (err u205))
(define-constant err-invalid-score (err u206))

;; Clarity score thresholds
(define-constant min-clarity-score u0)
(define-constant max-clarity-score u100)
(define-constant threshold-clear u75)
(define-constant threshold-moderate u50)
(define-constant threshold-unclear u25)

;; Data Variables
(define-data-var criteria-counter uint u0)
(define-data-var total-criteria uint u0)
(define-data-var total-translations uint u0)
(define-data-var decoder-ring-admin principal contract-owner)

;; Data Maps

;; Main criteria storage
(define-map criteria
  { criteria-id: uint }
  {
    original-text: (string-ascii 512),
    created-by: principal,
    created-at: uint,
    is-resolved: bool,
    clarity-score: uint,
    epic-id: (string-ascii 64),
    priority: uint
  }
)

;; Squad-specific translations
(define-map translations
  { criteria-id: uint, squad-name: (string-ascii 64) }
  {
    translated-text: (string-ascii 512),
    translator: principal,
    translated-at: uint,
    confidence-level: uint,
    notes: (string-ascii 256)
  }
)

;; Track translation count per criteria
(define-map criteria-translation-count
  { criteria-id: uint }
  { count: uint }
)

;; Squad permissions
(define-map squad-leads
  { squad-name: (string-ascii 64) }
  { lead: principal, is-active: bool }
)

;; Track which squads have translated which criteria
(define-map squad-translations
  { squad-name: (string-ascii 64), criteria-id: uint }
  { has-translated: bool }
)

;; Criteria resolution history
(define-map resolution-history
  { criteria-id: uint }
  {
    resolved-by: principal,
    resolved-at: uint,
    final-clarity-score: uint,
    resolution-notes: (string-ascii 256)
  }
)

;; Private Functions

(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-admin)
  (or
    (is-eq tx-sender contract-owner)
    (is-eq tx-sender (var-get decoder-ring-admin))
  )
)

(define-private (is-squad-lead (squad-name (string-ascii 64)))
  (match (map-get? squad-leads { squad-name: squad-name })
    squad-info (and (is-eq tx-sender (get lead squad-info)) (get is-active squad-info))
    false
  )
)

(define-private (calculate-clarity-score (translation-count uint))
  (if (>= translation-count u5)
    u90
    (if (>= translation-count u3)
      u70
      (if (>= translation-count u1)
        u40
        u10
      )
    )
  )
)

(define-private (increment-translation-count (criteria-id uint))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? criteria-translation-count { criteria-id: criteria-id })))
      (new-count (+ (get count current-count) u1))
    )
    (map-set criteria-translation-count
      { criteria-id: criteria-id }
      { count: new-count }
    )
    new-count
  )
)

;; Public Functions

;; Define a new acceptance criteria
(define-public (define-criteria (original-text (string-ascii 512)) (epic-id (string-ascii 64)) (priority uint))
  (let
    (
      (new-criteria-id (+ (var-get criteria-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> (len original-text) u0) err-invalid-input)
    (asserts! (> (len epic-id) u0) err-invalid-input)
    (asserts! (<= priority u5) err-invalid-input)
    
    (map-set criteria
      { criteria-id: new-criteria-id }
      {
        original-text: original-text,
        created-by: tx-sender,
        created-at: current-block,
        is-resolved: false,
        clarity-score: u10,
        epic-id: epic-id,
        priority: priority
      }
    )
    
    (map-set criteria-translation-count
      { criteria-id: new-criteria-id }
      { count: u0 }
    )
    
    (var-set criteria-counter new-criteria-id)
    (var-set total-criteria (+ (var-get total-criteria) u1))
    (ok new-criteria-id)
  )
)

;; Add a squad-specific translation
(define-public (add-translation 
  (criteria-id uint) 
  (squad-name (string-ascii 64)) 
  (translated-text (string-ascii 512))
  (confidence-level uint)
  (notes (string-ascii 256))
)
  (let
    (
      (criteria-data (unwrap! (map-get? criteria { criteria-id: criteria-id }) err-not-found))
      (current-block stacks-block-height)
      (already-translated (default-to { has-translated: false }
        (map-get? squad-translations { squad-name: squad-name, criteria-id: criteria-id })))
    )
    (asserts! (not (get is-resolved criteria-data)) err-already-resolved)
    (asserts! (> (len translated-text) u0) err-invalid-input)
    (asserts! (<= confidence-level u100) err-invalid-score)
    (asserts! (or (is-squad-lead squad-name) (is-admin)) err-unauthorized)
    (asserts! (not (get has-translated already-translated)) err-already-exists)
    
    (map-set translations
      { criteria-id: criteria-id, squad-name: squad-name }
      {
        translated-text: translated-text,
        translator: tx-sender,
        translated-at: current-block,
        confidence-level: confidence-level,
        notes: notes
      }
    )
    
    (map-set squad-translations
      { squad-name: squad-name, criteria-id: criteria-id }
      { has-translated: true }
    )
    
    (let
      (
        (new-count (increment-translation-count criteria-id))
        (new-clarity-score (calculate-clarity-score new-count))
      )
      (map-set criteria
        { criteria-id: criteria-id }
        (merge criteria-data { clarity-score: new-clarity-score })
      )
      (var-set total-translations (+ (var-get total-translations) u1))
      (ok true)
    )
  )
)

;; Update clarity score manually (admin only)
(define-public (update-clarity-score (criteria-id uint) (new-score uint))
  (let
    (
      (criteria-data (unwrap! (map-get? criteria { criteria-id: criteria-id }) err-not-found))
    )
    (asserts! (is-admin) err-unauthorized)
    (asserts! (not (get is-resolved criteria-data)) err-already-resolved)
    (asserts! (<= new-score max-clarity-score) err-invalid-score)
    (asserts! (>= new-score min-clarity-score) err-invalid-score)
    
    (map-set criteria
      { criteria-id: criteria-id }
      (merge criteria-data { clarity-score: new-score })
    )
    
    (ok true)
  )
)

;; Resolve a criteria (mark as complete)
(define-public (resolve-criteria (criteria-id uint) (resolution-notes (string-ascii 256)))
  (let
    (
      (criteria-data (unwrap! (map-get? criteria { criteria-id: criteria-id }) err-not-found))
      (current-block stacks-block-height)
    )
    (asserts! (is-admin) err-unauthorized)
    (asserts! (not (get is-resolved criteria-data)) err-already-resolved)
    
    (map-set criteria
      { criteria-id: criteria-id }
      (merge criteria-data { is-resolved: true })
    )
    
    (map-set resolution-history
      { criteria-id: criteria-id }
      {
        resolved-by: tx-sender,
        resolved-at: current-block,
        final-clarity-score: (get clarity-score criteria-data),
        resolution-notes: resolution-notes
      }
    )
    
    (ok true)
  )
)

;; Register a squad lead
(define-public (register-squad-lead (squad-name (string-ascii 64)) (lead-principal principal))
  (begin
    (asserts! (is-admin) err-unauthorized)
    (asserts! (> (len squad-name) u0) err-invalid-input)
    
    (map-set squad-leads
      { squad-name: squad-name }
      { lead: lead-principal, is-active: true }
    )
    
    (ok true)
  )
)

;; Deactivate a squad lead
(define-public (deactivate-squad-lead (squad-name (string-ascii 64)))
  (let
    (
      (squad-info (unwrap! (map-get? squad-leads { squad-name: squad-name }) err-not-found))
    )
    (asserts! (is-admin) err-unauthorized)
    
    (map-set squad-leads
      { squad-name: squad-name }
      (merge squad-info { is-active: false })
    )
    
    (ok true)
  )
)

;; Set decoder ring admin
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set decoder-ring-admin new-admin)
    (ok true)
  )
)

;; Read-only Functions

;; Get criteria details
(define-read-only (get-criteria (criteria-id uint))
  (map-get? criteria { criteria-id: criteria-id })
)

;; Get translation for specific squad
(define-read-only (get-translation (criteria-id uint) (squad-name (string-ascii 64)))
  (map-get? translations { criteria-id: criteria-id, squad-name: squad-name })
)

;; Get translation count for criteria
(define-read-only (get-translation-count (criteria-id uint))
  (ok (get count (default-to { count: u0 } (map-get? criteria-translation-count { criteria-id: criteria-id }))))
)

;; Get squad lead info
(define-read-only (get-squad-lead (squad-name (string-ascii 64)))
  (map-get? squad-leads { squad-name: squad-name })
)

;; Get resolution history
(define-read-only (get-resolution-history (criteria-id uint))
  (map-get? resolution-history { criteria-id: criteria-id })
)

;; Get total criteria count
(define-read-only (get-total-criteria)
  (ok (var-get total-criteria))
)

;; Get total translations count
(define-read-only (get-total-translations)
  (ok (var-get total-translations))
)

;; Get criteria counter
(define-read-only (get-criteria-counter)
  (ok (var-get criteria-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Get current admin
(define-read-only (get-admin)
  (ok (var-get decoder-ring-admin))
)

;; Check if criteria is resolved
(define-read-only (is-criteria-resolved (criteria-id uint))
  (match (map-get? criteria { criteria-id: criteria-id })
    criteria-data (ok (get is-resolved criteria-data))
    err-not-found
  )
)

;; Check if squad has translated criteria
(define-read-only (has-squad-translated (squad-name (string-ascii 64)) (criteria-id uint))
  (ok (get has-translated (default-to { has-translated: false } 
    (map-get? squad-translations { squad-name: squad-name, criteria-id: criteria-id }))))
)

;; title: acceptance-criteria-decoder-ring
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

