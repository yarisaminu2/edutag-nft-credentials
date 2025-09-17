;; Institution Registry Smart Contract
;; Manages authorized educational institutions that can issue academic credentials
;; Author: EduTag Team
;; Version: 1.0.0

;; === CONSTANTS ===
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INSTITUTION_NOT_FOUND (err u404))
(define-constant ERR_INSTITUTION_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_INSTITUTION_TYPE (err u400))
(define-constant ERR_INVALID_STATUS (err u403))
(define-constant ERR_EMPTY_NAME (err u402))

;; === DATA STRUCTURES ===

;; Institution types enumeration
(define-constant INSTITUTION_TYPE_UNIVERSITY u1)
(define-constant INSTITUTION_TYPE_COLLEGE u2)
(define-constant INSTITUTION_TYPE_TECHNICAL_SCHOOL u3)
(define-constant INSTITUTION_TYPE_COMMUNITY_COLLEGE u4)
(define-constant INSTITUTION_TYPE_PROFESSIONAL_SCHOOL u5)

;; Institution status enumeration
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_SUSPENDED u2)
(define-constant STATUS_REVOKED u3)

;; Institution data structure
(define-map institutions
  principal ;; institution wallet address
  {
    name: (string-ascii 100),
    institution-type: uint,
    registration-date: uint,
    status: uint,
    country: (string-ascii 50),
    accreditation-body: (string-ascii 100),
    website: (string-ascii 200),
    contact-email: (string-ascii 100)
  }
)

;; Track total number of institutions
(define-data-var total-institutions uint u0)

;; Map to track institution admins (who can manage institution data)
(define-map institution-admins
  { institution: principal, admin: principal }
  bool
)

;; === PRIVATE FUNCTIONS ===

;; Validate institution type
(define-private (is-valid-institution-type (institution-type uint))
  (or 
    (is-eq institution-type INSTITUTION_TYPE_UNIVERSITY)
    (or 
      (is-eq institution-type INSTITUTION_TYPE_COLLEGE)
      (or 
        (is-eq institution-type INSTITUTION_TYPE_TECHNICAL_SCHOOL)
        (or 
          (is-eq institution-type INSTITUTION_TYPE_COMMUNITY_COLLEGE)
          (is-eq institution-type INSTITUTION_TYPE_PROFESSIONAL_SCHOOL)
        )
      )
    )
  )
)

;; Validate institution status
(define-private (is-valid-status (status uint))
  (or 
    (is-eq status STATUS_ACTIVE)
    (or 
      (is-eq status STATUS_SUSPENDED)
      (is-eq status STATUS_REVOKED)
    )
  )
)

;; Check if institution exists
(define-private (institution-exists (institution principal))
  (is-some (map-get? institutions institution))
)

;; === PUBLIC FUNCTIONS ===

;; Register a new educational institution
(define-public (register-institution 
    (institution principal)
    (name (string-ascii 100))
    (institution-type uint)
    (country (string-ascii 50))
    (accreditation-body (string-ascii 100))
    (website (string-ascii 200))
    (contact-email (string-ascii 100))
  )
  (begin
    ;; Only contract owner can register institutions
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    
    ;; Validate inputs
    (asserts! (> (len name) u0) ERR_EMPTY_NAME)
    (asserts! (is-valid-institution-type institution-type) ERR_INVALID_INSTITUTION_TYPE)
    (asserts! (not (institution-exists institution)) ERR_INSTITUTION_ALREADY_EXISTS)
    
    ;; Register the institution
    (map-set institutions institution {
      name: name,
      institution-type: institution-type,
      registration-date: burn-block-height,
      status: STATUS_ACTIVE,
      country: country,
      accreditation-body: accreditation-body,
      website: website,
      contact-email: contact-email
    })
    
    ;; Add institution as its own admin
    (map-set institution-admins { institution: institution, admin: institution } true)
    
    ;; Increment total institutions counter
    (var-set total-institutions (+ (var-get total-institutions) u1))
    
    (print { 
      event: "institution-registered",
      institution: institution,
      name: name,
      type: institution-type,
      block-height: burn-block-height
    })
    
    (ok true)
  )
)

;; Update institution information
(define-public (update-institution-info
    (institution principal)
    (name (string-ascii 100))
    (country (string-ascii 50))
    (accreditation-body (string-ascii 100))
    (website (string-ascii 200))
    (contact-email (string-ascii 100))
  )
  (let 
    (
      (current-info (unwrap! (map-get? institutions institution) ERR_INSTITUTION_NOT_FOUND))
    )
    ;; Only contract owner or institution admin can update
    (asserts! 
      (or 
        (is-eq tx-sender CONTRACT_OWNER)
        (default-to false (map-get? institution-admins { institution: institution, admin: tx-sender }))
      ) 
      ERR_UNAUTHORIZED
    )
    
    ;; Validate inputs
    (asserts! (> (len name) u0) ERR_EMPTY_NAME)
    
    ;; Update institution information
    (map-set institutions institution {
      name: name,
      institution-type: (get institution-type current-info),
      registration-date: (get registration-date current-info),
      status: (get status current-info),
      country: country,
      accreditation-body: accreditation-body,
      website: website,
      contact-email: contact-email
    })
    
    (print { 
      event: "institution-updated",
      institution: institution,
      name: name,
      block-height: burn-block-height
    })
    
    (ok true)
  )
)

;; Change institution status (suspend, reactivate, or revoke)
(define-public (change-institution-status (institution principal) (new-status uint))
  (let 
    (
      (current-info (unwrap! (map-get? institutions institution) ERR_INSTITUTION_NOT_FOUND))
    )
    ;; Only contract owner can change status
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-valid-status new-status) ERR_INVALID_STATUS)
    
    ;; Update status
    (map-set institutions institution {
      name: (get name current-info),
      institution-type: (get institution-type current-info),
      registration-date: (get registration-date current-info),
      status: new-status,
      country: (get country current-info),
      accreditation-body: (get accreditation-body current-info),
      website: (get website current-info),
      contact-email: (get contact-email current-info)
    })
    
    (print { 
      event: "institution-status-changed",
      institution: institution,
      old-status: (get status current-info),
      new-status: new-status,
      block-height: burn-block-height
    })
    
    (ok true)
  )
)

;; Add institution admin (can manage institution data)
(define-public (add-institution-admin (institution principal) (admin principal))
  (begin
    ;; Only contract owner or existing institution admin can add new admins
    (asserts! 
      (or 
        (is-eq tx-sender CONTRACT_OWNER)
        (default-to false (map-get? institution-admins { institution: institution, admin: tx-sender }))
      ) 
      ERR_UNAUTHORIZED
    )
    (asserts! (institution-exists institution) ERR_INSTITUTION_NOT_FOUND)
    
    (map-set institution-admins { institution: institution, admin: admin } true)
    
    (print { 
      event: "institution-admin-added",
      institution: institution,
      admin: admin,
      block-height: burn-block-height
    })
    
    (ok true)
  )
)

;; Remove institution admin
(define-public (remove-institution-admin (institution principal) (admin principal))
  (begin
    ;; Only contract owner can remove admins
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (institution-exists institution) ERR_INSTITUTION_NOT_FOUND)
    
    ;; Cannot remove the institution itself as admin
    (asserts! (not (is-eq admin institution)) ERR_UNAUTHORIZED)
    
    (map-delete institution-admins { institution: institution, admin: admin })
    
    (print { 
      event: "institution-admin-removed",
      institution: institution,
      admin: admin,
      block-height: burn-block-height
    })
    
    (ok true)
  )
)

;; === READ-ONLY FUNCTIONS ===

;; Get institution details
(define-read-only (get-institution-info (institution principal))
  (map-get? institutions institution)
)

;; Check if institution is authorized to issue credentials
(define-read-only (is-authorized-institution (institution principal))
  (match (map-get? institutions institution)
    institution-info (is-eq (get status institution-info) STATUS_ACTIVE)
    false
  )
)

;; Check if an address is an admin for an institution
(define-read-only (is-institution-admin (institution principal) (admin principal))
  (default-to false (map-get? institution-admins { institution: institution, admin: admin }))
)

;; Get total number of registered institutions
(define-read-only (get-total-institutions)
  (var-get total-institutions)
)

;; Get institution status
(define-read-only (get-institution-status (institution principal))
  (match (map-get? institutions institution)
    institution-info (some (get status institution-info))
    none
  )
)

;; Get institution type
(define-read-only (get-institution-type (institution principal))
  (match (map-get? institutions institution)
    institution-info (some (get institution-type institution-info))
    none
  )
)

;; Get institution name
(define-read-only (get-institution-name (institution principal))
  (match (map-get? institutions institution)
    institution-info (some (get name institution-info))
    none
  )
)

;; Check if institution is suspended
(define-read-only (is-institution-suspended (institution principal))
  (match (map-get? institutions institution)
    institution-info (is-eq (get status institution-info) STATUS_SUSPENDED)
    false
  )
)

;; Check if institution is revoked
(define-read-only (is-institution-revoked (institution principal))
  (match (map-get? institutions institution)
    institution-info (is-eq (get status institution-info) STATUS_REVOKED)
    false
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  CONTRACT_OWNER
)


