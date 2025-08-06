;; Bridge Maintenance Scheduling Contract
;; Coordinates repairs, painting, and structural maintenance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-INVALID-INPUT (err u401))
(define-constant ERR-INFRASTRUCTURE-NOT-FOUND (err u402))
(define-constant ERR-CONTRACTOR-NOT-CERTIFIED (err u403))
(define-constant ERR-MAINTENANCE-NOT-FOUND (err u404))
(define-constant ERR-INVALID-STATUS-TRANSITION (err u405))

;; Data Variables
(define-data-var next-maintenance-id uint u1)
(define-data-var next-contractor-id uint u1)

;; Data Maps
(define-map maintenance-schedules
  { maintenance-id: uint }
  {
    infrastructure-id: uint,
    infrastructure-type: (string-ascii 50),
    maintenance-type: (string-ascii 100),
    description: (string-ascii 500),
    priority-level: uint,
    scheduled-block: uint,
    estimated-duration: uint,
    assigned-contractor: (optional principal),
    status: (string-ascii 20),
    created-block: uint,
    completed-block: (optional uint),
    actual-cost: (optional uint),
    notes: (string-ascii 500)
  }
)

(define-map certified-contractors
  { contractor: principal }
  {
    contractor-id: uint,
    company-name: (string-ascii 100),
    certification-level: uint,
    certification-expiry: uint,
    specializations: (list 10 (string-ascii 50)),
    max-project-value: uint,
    performance-rating: uint,
    active-projects: uint
  }
)

(define-map maintenance-history
  { infrastructure-id: uint, maintenance-type: (string-ascii 100) }
  {
    last-maintenance: uint,
    maintenance-count: uint,
    total-cost: uint,
    average-duration: uint
  }
)

(define-map contractor-performance
  { contractor: principal, year: uint }
  {
    projects-completed: uint,
    total-value: uint,
    average-rating: uint,
    on-time-completion: uint
  }
)

(define-map emergency-maintenance
  { infrastructure-id: uint, emergency-block: uint }
  {
    emergency-type: (string-ascii 100),
    severity-level: uint,
    immediate-action: (string-ascii 200),
    estimated-repair-cost: uint,
    reported-by: principal
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-certified-contractor (contractor principal))
  (match (map-get? certified-contractors { contractor: contractor })
    certification (> (get certification-expiry certification) block-height)
    false
  )
)

;; Contractor Management Functions
(define-public (certify-contractor (contractor principal)
                                  (company-name (string-ascii 100))
                                  (certification-level uint)
                                  (duration-blocks uint)
                                  (specializations (list 10 (string-ascii 50)))
                                  (max-project-value uint))
  (let ((contractor-id (var-get next-contractor-id)))
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> (len company-name) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= certification-level u1) (<= certification-level u5)) ERR-INVALID-INPUT)
    (asserts! (> duration-blocks u0) ERR-INVALID-INPUT)
    (asserts! (> max-project-value u0) ERR-INVALID-INPUT)

    (map-set certified-contractors
      { contractor: contractor }
      {
        contractor-id: contractor-id,
        company-name: company-name,
        certification-level: certification-level,
        certification-expiry: (+ block-height duration-blocks),
        specializations: specializations,
        max-project-value: max-project-value,
        performance-rating: u5, ;; Start with neutral rating
        active-projects: u0
      }
    )

    (var-set next-contractor-id (+ contractor-id u1))
    (ok contractor-id)
  )
)

;; Maintenance Scheduling Functions
(define-public (schedule-maintenance (infrastructure-id uint)
                                    (infrastructure-type (string-ascii 50))
                                    (maintenance-type (string-ascii 100))
                                    (description (string-ascii 500))
                                    (priority-level uint)
                                    (scheduled-block uint)
                                    (estimated-duration uint))
  (let ((maintenance-id (var-get next-maintenance-id)))
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> infrastructure-id u0) ERR-INVALID-INPUT)
    (asserts! (> (len maintenance-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= priority-level u1) (<= priority-level u5)) ERR-INVALID-INPUT)
    (asserts! (> scheduled-block block-height) ERR-INVALID-INPUT)
    (asserts! (> estimated-duration u0) ERR-INVALID-INPUT)

    (map-set maintenance-schedules
      { maintenance-id: maintenance-id }
      {
        infrastructure-id: infrastructure-id,
        infrastructure-type: infrastructure-type,
        maintenance-type: maintenance-type,
        description: description,
        priority-level: priority-level,
        scheduled-block: scheduled-block,
        estimated-duration: estimated-duration,
        assigned-contractor: none,
        status: "scheduled",
        created-block: block-height,
        completed-block: none,
        actual-cost: none,
        notes: ""
      }
    )

    (var-set next-maintenance-id (+ maintenance-id u1))
    (ok maintenance-id)
  )
)

;; Contractor Assignment
(define-public (assign-contractor (maintenance-id uint) (contractor principal))
  (let ((maintenance-data (unwrap! (map-get? maintenance-schedules { maintenance-id: maintenance-id })
                                  ERR-MAINTENANCE-NOT-FOUND))
        (contractor-data (unwrap! (map-get? certified-contractors { contractor: contractor })
                                 ERR-CONTRACTOR-NOT-CERTIFIED)))

    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-certified-contractor contractor) ERR-CONTRACTOR-NOT-CERTIFIED)
    (asserts! (is-eq (get status maintenance-data) "scheduled") ERR-INVALID-STATUS-TRANSITION)

    ;; Update maintenance record
    (map-set maintenance-schedules
      { maintenance-id: maintenance-id }
      (merge maintenance-data {
        assigned-contractor: (some contractor),
        status: "assigned"
      })
    )

    ;; Update contractor active projects count
    (map-set certified-contractors
      { contractor: contractor }
      (merge contractor-data {
        active-projects: (+ (get active-projects contractor-data) u1)
      })
    )

    (ok true)
  )
)

;; Maintenance Status Updates
(define-public (start-maintenance (maintenance-id uint))
  (let ((maintenance-data (unwrap! (map-get? maintenance-schedules { maintenance-id: maintenance-id })
                                  ERR-MAINTENANCE-NOT-FOUND)))

    (asserts! (or (is-contract-owner)
                  (is-eq (some tx-sender) (get assigned-contractor maintenance-data)))
              ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status maintenance-data) "assigned") ERR-INVALID-STATUS-TRANSITION)

    (map-set maintenance-schedules
      { maintenance-id: maintenance-id }
      (merge maintenance-data { status: "in-progress" })
    )
    (ok true)
  )
)

(define-public (complete-maintenance (maintenance-id uint)
                                    (actual-cost uint)
                                    (completion-notes (string-ascii 500)))
  (let ((maintenance-data (unwrap! (map-get? maintenance-schedules { maintenance-id: maintenance-id })
                                  ERR-MAINTENANCE-NOT-FOUND))
        (contractor (unwrap! (get assigned-contractor maintenance-data) ERR-NOT-AUTHORIZED)))

    (asserts! (or (is-contract-owner) (is-eq tx-sender contractor)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status maintenance-data) "in-progress") ERR-INVALID-STATUS-TRANSITION)
    (asserts! (> actual-cost u0) ERR-INVALID-INPUT)

    ;; Update maintenance record
    (map-set maintenance-schedules
      { maintenance-id: maintenance-id }
      (merge maintenance-data {
        status: "completed",
        completed-block: (some block-height),
        actual-cost: (some actual-cost),
        notes: completion-notes
      })
    )

    ;; Update maintenance history
    (let ((infrastructure-id (get infrastructure-id maintenance-data))
          (maintenance-type (get maintenance-type maintenance-data))
          (history (default-to
                     { last-maintenance: u0, maintenance-count: u0, total-cost: u0, average-duration: u0 }
                     (map-get? maintenance-history
                              { infrastructure-id: infrastructure-id, maintenance-type: maintenance-type }))))

      (map-set maintenance-history
        { infrastructure-id: infrastructure-id, maintenance-type: maintenance-type }
        {
          last-maintenance: block-height,
          maintenance-count: (+ (get maintenance-count history) u1),
          total-cost: (+ (get total-cost history) actual-cost),
          average-duration: (/ (+ (* (get average-duration history) (get maintenance-count history))
                                 (- block-height (get created-block maintenance-data)))
                              (+ (get maintenance-count history) u1))
        }
      )
    )

    ;; Update contractor performance
    (let ((contractor-data (unwrap! (map-get? certified-contractors { contractor: contractor })
                                   ERR-CONTRACTOR-NOT-CERTIFIED)))
      (map-set certified-contractors
        { contractor: contractor }
        (merge contractor-data {
          active-projects: (- (get active-projects contractor-data) u1)
        })
      )
    )

    (ok true)
  )
)

;; Emergency Maintenance
(define-public (report-emergency-maintenance (infrastructure-id uint)
                                           (emergency-type (string-ascii 100))
                                           (severity-level uint)
                                           (immediate-action (string-ascii 200))
                                           (estimated-repair-cost uint))
  (begin
    (asserts! (> infrastructure-id u0) ERR-INVALID-INPUT)
    (asserts! (> (len emergency-type) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= severity-level u1) (<= severity-level u5)) ERR-INVALID-INPUT)
    (asserts! (> (len immediate-action) u0) ERR-INVALID-INPUT)
    (asserts! (> estimated-repair-cost u0) ERR-INVALID-INPUT)

    (map-set emergency-maintenance
      { infrastructure-id: infrastructure-id, emergency-block: block-height }
      {
        emergency-type: emergency-type,
        severity-level: severity-level,
        immediate-action: immediate-action,
        estimated-repair-cost: estimated-repair-cost,
        reported-by: tx-sender
      }
    )

    ;; Auto-schedule emergency maintenance if severity is high
    (if (>= severity-level u4)
        (schedule-maintenance infrastructure-id
                            "bridge"
                            emergency-type
                            immediate-action
                            u5 ;; highest priority
                            (+ block-height u10) ;; schedule soon
                            u100) ;; estimated duration
        (ok u0))
  )
)

;; Query Functions
(define-read-only (get-maintenance-info (maintenance-id uint))
  (map-get? maintenance-schedules { maintenance-id: maintenance-id })
)

(define-read-only (get-contractor-info (contractor principal))
  (map-get? certified-contractors { contractor: contractor })
)

(define-read-only (get-maintenance-history (infrastructure-id uint) (maintenance-type (string-ascii 100)))
  (map-get? maintenance-history { infrastructure-id: infrastructure-id, maintenance-type: maintenance-type })
)

(define-read-only (get-emergency-maintenance (infrastructure-id uint) (emergency-block uint))
  (map-get? emergency-maintenance { infrastructure-id: infrastructure-id, emergency-block: emergency-block })
)

(define-read-only (get-contractor-performance (contractor principal) (year uint))
  (map-get? contractor-performance { contractor: contractor, year: year })
)

(define-read-only (is-maintenance-overdue (maintenance-id uint))
  (match (map-get? maintenance-schedules { maintenance-id: maintenance-id })
    maintenance-data
      (and (< (get scheduled-block maintenance-data) block-height)
           (not (is-eq (get status maintenance-data) "completed")))
    false
  )
)

(define-read-only (get-upcoming-maintenance (blocks-ahead uint))
  (let ((target-block (+ block-height blocks-ahead)))
    ;; This would return maintenance scheduled within the specified blocks
    ;; Implementation would require iteration through maintenance records
    (ok target-block)
  )
)

;; Administrative Functions
(define-public (update-maintenance-priority (maintenance-id uint) (new-priority uint))
  (let ((maintenance-data (unwrap! (map-get? maintenance-schedules { maintenance-id: maintenance-id })
                                  ERR-MAINTENANCE-NOT-FOUND)))
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= new-priority u1) (<= new-priority u5)) ERR-INVALID-INPUT)

    (map-set maintenance-schedules
      { maintenance-id: maintenance-id }
      (merge maintenance-data { priority-level: new-priority })
    )
    (ok true)
  )
)

(define-public (cancel-maintenance (maintenance-id uint) (reason (string-ascii 200)))
  (let ((maintenance-data (unwrap! (map-get? maintenance-schedules { maintenance-id: maintenance-id })
                                  ERR-MAINTENANCE-NOT-FOUND)))
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status maintenance-data) "completed")) ERR-INVALID-STATUS-TRANSITION)

    (map-set maintenance-schedules
      { maintenance-id: maintenance-id }
      (merge maintenance-data {
        status: "cancelled",
        notes: reason
      })
    )
    (ok true)
  )
)
