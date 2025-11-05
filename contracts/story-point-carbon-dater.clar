;; Story Point Carbon Dater
;; Determines the geological age of 'quick fixes' in sprint boards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-input (err u105))

;; Time constants for age calculation
(define-constant blocks-per-day u144) ;; Approximately 144 blocks per day
(define-constant blocks-per-week u1008)
(define-constant blocks-per-month u4320)
(define-constant blocks-per-quarter u12960)

;; Data Variables
(define-data-var story-counter uint u0)
(define-data-var total-stories uint u0)
(define-data-var archaeologist principal contract-owner)

;; Story status enumeration
(define-constant status-registered u1)
(define-constant status-in-progress u2)
(define-constant status-completed u3)
(define-constant status-abandoned u4)

;; Data Maps
(define-map stories
  { story-id: uint }
  {
    description: (string-ascii 256),
    story-points: uint,
    created-at: uint,
    completed-at: (optional uint),
    status: uint,
    owner: principal,
    sprint-number: uint,
    tags: (string-ascii 128)
  }
)

(define-map story-metadata
  { story-id: uint }
  {
    last-updated: uint,
    update-count: uint,
    is-quick-fix: bool,
    geological-age-days: uint
  }
)

(define-map archaeologist-permissions
  { archaeologist: principal }
  { can-modify: bool }
)

;; Private Functions

(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-archaeologist)
  (or
    (is-eq tx-sender contract-owner)
    (is-eq tx-sender (var-get archaeologist))
    (default-to false (get can-modify (map-get? archaeologist-permissions { archaeologist: tx-sender })))
  )
)

(define-private (calculate-age-in-blocks (created-at uint) (completed-at uint))
  (if (> completed-at created-at)
    (- completed-at created-at)
    u0
  )
)

(define-private (blocks-to-days (blocks uint))
  (/ blocks blocks-per-day)
)

(define-private (blocks-to-weeks (blocks uint))
  (/ blocks blocks-per-week)
)

(define-private (blocks-to-months (blocks uint))
  (/ blocks blocks-per-month)
)

;; Public Functions

;; Register a new story
(define-public (register-story (description (string-ascii 256)) (story-points uint) (sprint-number uint) (tags (string-ascii 128)))
  (let
    (
      (new-story-id (+ (var-get story-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> story-points u0) err-invalid-input)
    
    (map-set stories
      { story-id: new-story-id }
      {
        description: description,
        story-points: story-points,
        created-at: current-block,
        completed-at: none,
        status: status-registered,
        owner: tx-sender,
        sprint-number: sprint-number,
        tags: tags
      }
    )
    
    (map-set story-metadata
      { story-id: new-story-id }
      {
        last-updated: current-block,
        update-count: u0,
        is-quick-fix: (is-eq tags "quick-fix"),
        geological-age-days: u0
      }
    )
    
    (var-set story-counter new-story-id)
    (var-set total-stories (+ (var-get total-stories) u1))
    (ok new-story-id)
  )
)

;; Mark story as completed
(define-public (mark-completed (story-id uint))
  (let
    (
      (story (unwrap! (map-get? stories { story-id: story-id }) err-not-found))
      (metadata (unwrap! (map-get? story-metadata { story-id: story-id }) err-not-found))
      (current-block stacks-block-height)
      (age-blocks (calculate-age-in-blocks (get created-at story) current-block))
      (age-days (blocks-to-days age-blocks))
    )
    (asserts! (is-eq (get owner story) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status story) status-in-progress) err-invalid-status)
    
    (map-set stories
      { story-id: story-id }
      (merge story { 
        completed-at: (some current-block),
        status: status-completed
      })
    )
    
    (map-set story-metadata
      { story-id: story-id }
      (merge metadata {
        last-updated: current-block,
        update-count: (+ (get update-count metadata) u1),
        geological-age-days: age-days
      })
    )
    
    (ok true)
  )
)

;; Start story progress
(define-public (start-story (story-id uint))
  (let
    (
      (story (unwrap! (map-get? stories { story-id: story-id }) err-not-found))
      (metadata (unwrap! (map-get? story-metadata { story-id: story-id }) err-not-found))
    )
    (asserts! (is-eq (get owner story) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status story) status-registered) err-invalid-status)
    
    (map-set stories
      { story-id: story-id }
      (merge story { status: status-in-progress })
    )
    
    (map-set story-metadata
      { story-id: story-id }
      (merge metadata {
        last-updated: stacks-block-height,
        update-count: (+ (get update-count metadata) u1)
      })
    )
    
    (ok true)
  )
)

;; Calculate current age of a story
(define-public (calculate-age (story-id uint))
  (let
    (
      (story (unwrap! (map-get? stories { story-id: story-id }) err-not-found))
      (created-at (get created-at story))
      (end-block (default-to stacks-block-height (get completed-at story)))
      (age-blocks (calculate-age-in-blocks created-at end-block))
    )
    (ok {
      age-in-blocks: age-blocks,
      age-in-days: (blocks-to-days age-blocks),
      age-in-weeks: (blocks-to-weeks age-blocks),
      age-in-months: (blocks-to-months age-blocks)
    })
  )
)

;; Abandon a story
(define-public (abandon-story (story-id uint))
  (let
    (
      (story (unwrap! (map-get? stories { story-id: story-id }) err-not-found))
    )
    (asserts! (or (is-eq (get owner story) tx-sender) (is-authorized-archaeologist)) err-unauthorized)
    
    (map-set stories
      { story-id: story-id }
      (merge story { status: status-abandoned })
    )
    
    (ok true)
  )
)

;; Set archaeologist role
(define-public (set-archaeologist (new-archaeologist principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    (var-set archaeologist new-archaeologist)
    (ok true)
  )
)

;; Grant archaeologist permissions
(define-public (grant-archaeologist-permission (archaeologist-principal principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    (map-set archaeologist-permissions
      { archaeologist: archaeologist-principal }
      { can-modify: true }
    )
    (ok true)
  )
)

;; Revoke archaeologist permissions
(define-public (revoke-archaeologist-permission (archaeologist-principal principal))
  (begin
    (asserts! (is-owner) err-owner-only)
    (map-set archaeologist-permissions
      { archaeologist: archaeologist-principal }
      { can-modify: false }
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get story details
(define-read-only (get-story (story-id uint))
  (map-get? stories { story-id: story-id })
)

;; Get story metadata
(define-read-only (get-story-metadata (story-id uint))
  (map-get? story-metadata { story-id: story-id })
)

;; Get total stories count
(define-read-only (get-total-stories)
  (ok (var-get total-stories))
)

;; Get current story counter
(define-read-only (get-story-counter)
  (ok (var-get story-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Get current archaeologist
(define-read-only (get-archaeologist)
  (ok (var-get archaeologist))
)

;; Check if principal has archaeologist permissions
(define-read-only (has-archaeologist-permission (archaeologist-principal principal))
  (ok (default-to false (get can-modify (map-get? archaeologist-permissions { archaeologist: archaeologist-principal }))))
)

;; Get story age in geological time
(define-read-only (get-geological-age (story-id uint))
  (let
    (
      (metadata (unwrap! (map-get? story-metadata { story-id: story-id }) err-not-found))
    )
    (ok (get geological-age-days metadata))
  )
)

;; title: story-point-carbon-dater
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

