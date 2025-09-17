;; Academic Credentials NFT Smart Contract
;; Issues and manages academic credentials as Non-Fungible Tokens (NFTs)
;; Author: EduTag Team
;; Version: 1.0.0

;; === IMPORTS ===
;; Use the SIP-009 NFT trait for compliance
;; (impl-trait .sip-009-nft-trait.sip-009-nft-trait)

;; === CONSTANTS ===
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_DEGREE_TYPE (err u400))
(define-constant ERR_INVALID_TOKEN_ID (err u402))
(define-constant ERR_INVALID_RECIPIENT (err u403))
(define-constant ERR_INSTITUTION_NOT_AUTHORIZED (err u405))
(define-constant ERR_EMPTY_FIELD (err u406))
(define-constant ERR_INVALID_DATE (err u407))

;; === DEGREE TYPES ===
(define-constant DEGREE_TYPE_BACHELOR u1)
(define-constant DEGREE_TYPE_MASTER u2)
(define-constant DEGREE_TYPE_DOCTORATE u3)
(define-constant DEGREE_TYPE_CERTIFICATE u4)
(define-constant DEGREE_TYPE_DIPLOMA u5)

;; === NFT DEFINITION ===
(define-non-fungible-token academic-credential uint)

;; === DATA VARIABLES ===
(define-data-var last-token-id uint u0)
(define-data-var total-credentials uint u0)
(define-data-var contract-uri (string-utf8 256) u"https://edutag.education/metadata/")

;; === DATA MAPS ===

;; Main credential metadata storage
(define-map credentials
  uint ;; token-id
  {
    student: principal,
    institution: principal,
    degree-type: uint,
    field-of-study: (string-ascii 100),
    graduation-date: uint,
    issue-date: uint,
    credential-hash: (buff 32),
    institution-signature: (string-ascii 200),
    gpa: (optional (string-ascii 10)),
    honors: (optional (string-ascii 50))
  }
)

;; Token URI mapping for metadata
(define-map token-uris
  uint ;; token-id
  (string-utf8 256) ;; metadata URI
)

;; Student credentials index (for easy lookup)
(define-map student-credentials
  principal ;; student address
  (list 20 uint) ;; list of token IDs owned by student
)

;; Institution credentials index
(define-map institution-credentials
  principal ;; institution address
  (list 100 uint) ;; list of token IDs issued by institution
)

;; Credential verification status
(define-map credential-status
  uint ;; token-id
  {
    is-valid: bool,
    revoked-date: (optional uint),
    revoked-reason: (optional (string-ascii 200))
  }
)

;; === PRIVATE FUNCTIONS ===

;; Check if institution is authorized (placeholder for integration)
(define-private (is-institution-authorized (institution principal))
  ;; In real implementation, this would check the institution-registry contract
  ;; For now, we'll use a simplified check
  true
)

;; Validate degree type
(define-private (is-valid-degree-type (degree-type uint))
  (or 
    (is-eq degree-type DEGREE_TYPE_BACHELOR)
    (or 
      (is-eq degree-type DEGREE_TYPE_MASTER)
      (or 
        (is-eq degree-type DEGREE_TYPE_DOCTORATE)
        (or 
          (is-eq degree-type DEGREE_TYPE_CERTIFICATE)
          (is-eq degree-type DEGREE_TYPE_DIPLOMA)
        )
      )
    )
  )
)

;; Generate next token ID
(define-private (get-next-token-id)
  (let 
    (
      (next-id (+ (var-get last-token-id) u1))
    )
    (var-set last-token-id next-id)
    next-id
  )
)

;; Add token to student's credential list
(define-private (add-to-student-credentials (student principal) (token-id uint))
  (let 
    (
      (current-credentials (default-to (list) (map-get? student-credentials student)))
    )
    (map-set student-credentials student (unwrap! (as-max-len? (append current-credentials token-id) u20) (err u999)))
    (ok true)
  )
)

;; Add token to institution's credential list
(define-private (add-to-institution-credentials (institution principal) (token-id uint))
  (let 
    (
      (current-credentials (default-to (list) (map-get? institution-credentials institution)))
    )
    (map-set institution-credentials institution (unwrap! (as-max-len? (append current-credentials token-id) u100) (err u999)))
    (ok true)
  )
)

;; Generate credential hash for verification
(define-private (generate-credential-hash 
    (student principal)
    (institution principal)
    (degree-type uint)
    (field-of-study (string-ascii 100))
    (graduation-date uint)
  )
  (keccak256 
    (concat 
      (concat 
        (unwrap-panic (to-consensus-buff? student))
        (unwrap-panic (to-consensus-buff? institution))
      )
      (concat 
        (unwrap-panic (to-consensus-buff? degree-type))
        (concat 
          (unwrap-panic (to-consensus-buff? field-of-study))
          (unwrap-panic (to-consensus-buff? graduation-date))
        )
      )
    )
  )
)

;; === PUBLIC FUNCTIONS ===

;; Mint a new academic credential NFT
(define-public (mint-credential
    (recipient principal)
    (institution principal)
    (degree-type uint)
    (field-of-study (string-ascii 100))
    (graduation-date uint)
    (institution-signature (string-ascii 200))
    (gpa (optional (string-ascii 10)))
    (honors (optional (string-ascii 50)))
    (token-uri (string-utf8 256))
  )
  (let 
    (
      (token-id (get-next-token-id))
      (credential-hash (generate-credential-hash recipient institution degree-type field-of-study graduation-date))
    )
    ;; Validate inputs
    (asserts! (is-valid-degree-type degree-type) ERR_INVALID_DEGREE_TYPE)
    (asserts! (> (len field-of-study) u0) ERR_EMPTY_FIELD)
    (asserts! (> graduation-date u0) ERR_INVALID_DATE)
    (asserts! (is-institution-authorized institution) ERR_INSTITUTION_NOT_AUTHORIZED)
    
    ;; Only authorized institutions can mint credentials
    (asserts! (or (is-eq tx-sender institution) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    
    ;; Mint the NFT
    (try! (nft-mint? academic-credential token-id recipient))
    
    ;; Store credential metadata
    (map-set credentials token-id {
      student: recipient,
      institution: institution,
      degree-type: degree-type,
      field-of-study: field-of-study,
      graduation-date: graduation-date,
      issue-date: burn-block-height,
      credential-hash: credential-hash,
      institution-signature: institution-signature,
      gpa: gpa,
      honors: honors
    })
    
    ;; Set token URI
    (map-set token-uris token-id token-uri)
    
    ;; Set initial credential status as valid
    (map-set credential-status token-id {
      is-valid: true,
      revoked-date: none,
      revoked-reason: none
    })
    
    ;; Update indexes
    (try! (add-to-student-credentials recipient token-id))
    (try! (add-to-institution-credentials institution token-id))
    
    ;; Increment total credentials counter
    (var-set total-credentials (+ (var-get total-credentials) u1))
    
    ;; Emit event
    (print {
      event: "credential-minted",
      token-id: token-id,
      recipient: recipient,
      institution: institution,
      degree-type: degree-type,
      field-of-study: field-of-study,
      graduation-date: graduation-date,
      block-height: burn-block-height
    })
    
    (ok token-id)
  )
)

;; Transfer credential NFT
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    ;; Check that sender owns the token
    (asserts! (is-eq (some sender) (nft-get-owner? academic-credential token-id)) ERR_UNAUTHORIZED)
    
    ;; Check that the sender is the transaction sender
    (asserts! (is-eq tx-sender sender) ERR_UNAUTHORIZED)
    
    ;; Execute the transfer
    (try! (nft-transfer? academic-credential token-id sender recipient))
    
    ;; Emit event
    (print {
      event: "credential-transferred",
      token-id: token-id,
      from: sender,
      to: recipient,
      block-height: burn-block-height
    })
    
    (ok true)
  )
)

;; Revoke a credential (only by issuing institution or contract owner)
(define-public (revoke-credential (token-id uint) (reason (string-ascii 200)))
  (let 
    (
      (credential (unwrap! (map-get? credentials token-id) ERR_NOT_FOUND))
      (current-status (unwrap! (map-get? credential-status token-id) ERR_NOT_FOUND))
    )
    ;; Only institution that issued the credential or contract owner can revoke
    (asserts! 
      (or 
        (is-eq tx-sender (get institution credential))
        (is-eq tx-sender CONTRACT_OWNER)
      ) 
      ERR_UNAUTHORIZED
    )
    
    ;; Update credential status
    (map-set credential-status token-id {
      is-valid: false,
      revoked-date: (some burn-block-height),
      revoked-reason: (some reason)
    })
    
    ;; Emit event
    (print {
      event: "credential-revoked",
      token-id: token-id,
      institution: (get institution credential),
      reason: reason,
      block-height: burn-block-height
    })
    
    (ok true)
  )
)

;; Update token URI (only by contract owner)
(define-public (set-token-uri (token-id uint) (new-uri (string-utf8 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-some (map-get? credentials token-id)) ERR_NOT_FOUND)
    
    (map-set token-uris token-id new-uri)
    
    (ok true)
  )
)

;; Update contract base URI (only by contract owner)
(define-public (set-contract-uri (new-uri (string-utf8 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-uri new-uri)
    (ok true)
  )
)

;; === READ-ONLY FUNCTIONS ===

;; Get the owner of a token
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? academic-credential token-id))
)

;; Get the last token ID
(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

;; Get token URI
(define-read-only (get-token-uri (token-id uint))
  (ok (map-get? token-uris token-id))
)

;; Get contract URI
(define-read-only (get-contract-uri)
  (ok (var-get contract-uri))
)

;; Get credential details
(define-read-only (get-credential-details (token-id uint))
  (map-get? credentials token-id)
)

;; Verify credential authenticity
(define-read-only (verify-credential (token-id uint))
  (match (map-get? credential-status token-id)
    status-info (ok (get is-valid status-info))
    (ok false)
  )
)

;; Get credential status (including revocation info)
(define-read-only (get-credential-status (token-id uint))
  (map-get? credential-status token-id)
)

;; Get student's credentials
(define-read-only (get-student-credentials (student principal))
  (default-to (list) (map-get? student-credentials student))
)

;; Get institution's issued credentials
(define-read-only (get-institution-credentials (institution principal))
  (default-to (list) (map-get? institution-credentials institution))
)

;; Get total number of credentials issued
(define-read-only (get-total-credentials)
  (var-get total-credentials)
)

;; Check if credential exists
(define-read-only (credential-exists (token-id uint))
  (is-some (map-get? credentials token-id))
)

;; Get credential hash for verification
(define-read-only (get-credential-hash (token-id uint))
  (match (map-get? credentials token-id)
    credential-info (some (get credential-hash credential-info))
    none
  )
)

;; Get degree type string representation
(define-read-only (get-degree-type-name (degree-type uint))
  (if (is-eq degree-type DEGREE_TYPE_BACHELOR)
    (some "Bachelor's Degree")
    (if (is-eq degree-type DEGREE_TYPE_MASTER)
      (some "Master's Degree")
      (if (is-eq degree-type DEGREE_TYPE_DOCTORATE)
        (some "Doctoral Degree")
        (if (is-eq degree-type DEGREE_TYPE_CERTIFICATE)
          (some "Professional Certificate")
          (if (is-eq degree-type DEGREE_TYPE_DIPLOMA)
            (some "Diploma")
            none
          )
        )
      )
    )
  )
)

;; Get credentials by degree type
(define-read-only (get-credentials-by-type (degree-type uint))
  ;; This would return a filtered list in a real implementation
  ;; For now, we'll return the total count of that type
  (ok degree-type)
)


