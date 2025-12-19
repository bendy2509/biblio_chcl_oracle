-- ============================================================
-- BASE DE DONNEES ORACLE : BIBLIOTHEQUE UNIVERSITAIRE
-- Campus Henry Christophe de Limonade
-- Auteur : Bendy SERVILUS
-- Tous les mots de passe utilisateurs : bsbs
-- Execution initiale : SYSTEM
-- ============================================================

-- ============================================================
-- CREATION DES TABLESPACES
-- ============================================================

CREATE TABLESPACE TS_BIBLIO_DATA
    DATAFILE 'ts_biblio_data.dbf'
    SIZE 100M
    AUTOEXTEND ON NEXT 50M MAXSIZE 500M
    EXTENT MANAGEMENT LOCAL
    SEGMENT SPACE MANAGEMENT AUTO;

CREATE TABLESPACE TS_BIBLIO_INDEX
    DATAFILE 'ts_biblio_index.dbf'
    SIZE 50M
    AUTOEXTEND ON NEXT 25M MAXSIZE 250M
    EXTENT MANAGEMENT LOCAL
    SEGMENT SPACE MANAGEMENT AUTO;

CREATE TEMPORARY TABLESPACE TS_BIBLIO_TEMP
    TEMPFILE 'ts_biblio_temp.dbf'
    SIZE 50M
    AUTOEXTEND ON NEXT 25M MAXSIZE 200M
    EXTENT MANAGEMENT LOCAL;

-- ============================================================
-- CREATION DES PROFILS
-- ============================================================

CREATE PROFILE PROFIL_ETUDIANT LIMIT
    SESSIONS_PER_USER 1
    IDLE_TIME 30
    PASSWORD_LIFE_TIME 180
    PASSWORD_REUSE_TIME 365
    PASSWORD_REUSE_MAX 5
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LOCK_TIME 1;

CREATE PROFILE PROFIL_ADMIN LIMIT
    SESSIONS_PER_USER UNLIMITED
    IDLE_TIME UNLIMITED
    PASSWORD_LIFE_TIME UNLIMITED
    PASSWORD_REUSE_TIME UNLIMITED
    PASSWORD_REUSE_MAX UNLIMITED
    FAILED_LOGIN_ATTEMPTS UNLIMITED
    PASSWORD_LOCK_TIME UNLIMITED;

-- ============================================================
-- CREATION DES UTILISATEURS
-- ============================================================

CREATE USER ADMIN_BIBLIO IDENTIFIED BY bsbs
    DEFAULT TABLESPACE TS_BIBLIO_DATA
    TEMPORARY TABLESPACE TS_BIBLIO_TEMP
    QUOTA UNLIMITED ON TS_BIBLIO_DATA
    QUOTA UNLIMITED ON TS_BIBLIO_INDEX
    PROFILE PROFIL_ADMIN;

CREATE USER GEST_LIBRAIRE IDENTIFIED BY bsbs
    DEFAULT TABLESPACE TS_BIBLIO_DATA
    TEMPORARY TABLESPACE TS_BIBLIO_TEMP
    QUOTA 200M ON TS_BIBLIO_DATA
    QUOTA 100M ON TS_BIBLIO_INDEX
    PROFILE PROFIL_ADMIN;

CREATE USER ETUDIANT_01 IDENTIFIED BY bsbs
    DEFAULT TABLESPACE TS_BIBLIO_DATA
    TEMPORARY TABLESPACE TS_BIBLIO_TEMP
    QUOTA 50M ON TS_BIBLIO_DATA
    PROFILE PROFIL_ETUDIANT;

CREATE USER ETUDIANT_02 IDENTIFIED BY bsbs
    DEFAULT TABLESPACE TS_BIBLIO_DATA
    TEMPORARY TABLESPACE TS_BIBLIO_TEMP
    QUOTA 50M ON TS_BIBLIO_DATA
    PROFILE PROFIL_ETUDIANT;

-- ============================================================
-- ATTRIBUTION DES PRIVILEGES
-- ============================================================

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW,
    CREATE SEQUENCE, CREATE PROCEDURE, CREATE TRIGGER
    TO ADMIN_BIBLIO;

CREATE ROLE ROLE_GESTIONNAIRE;
GRANT CREATE SESSION TO ROLE_GESTIONNAIRE;

GRANT ROLE_GESTIONNAIRE TO GEST_LIBRAIRE;

CREATE ROLE ROLE_ETUDIANT;
GRANT CREATE SESSION TO ROLE_ETUDIANT;

GRANT ROLE_ETUDIANT TO ETUDIANT_01;
GRANT ROLE_ETUDIANT TO ETUDIANT_02;

-- ============================================================
-- CONNEXION ADMIN_BIBLIO
-- Dans DataGrip je fais les manipulations en tant qu'utilisateur ADMIN_BIBLIO
-- ============================================================
-- Dans sqlplus ou sqlcl, utilisez la commande suivante :
-- CONN ADMIN_BIBLIO/bsbs

-- ============================================================
-- SEQUENCES
-- ============================================================

CREATE SEQUENCE SEQ_LIVRE START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_ETUDIANT START WITH 1000 INCREMENT BY 1 NOCACHE NOCYCLE;
CREATE SEQUENCE SEQ_EMPRUNT START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;

-- ============================================================
-- TABLES
-- ============================================================
CREATE TABLE LIVRES
(
    id_livre                   NUMBER PRIMARY KEY,
    titre                      VARCHAR2(200) NOT NULL,
    auteur                     VARCHAR2(100) NOT NULL,
    isbn                       VARCHAR2(20),
    nb_exemplaires             NUMBER       DEFAULT 1,
    nb_exemplaires_disponibles NUMBER       DEFAULT 1,
    date_acquisition           DATE         DEFAULT SYSDATE,
    statut                     VARCHAR2(20) DEFAULT 'DISPONIBLE'
        CHECK (statut IN ('DISPONIBLE', 'EMPRUNTE', 'EN_REPARATION', 'PERDU'))
) TABLESPACE TS_BIBLIO_DATA;

CREATE INDEX IDX_LIVRES_TITRE ON LIVRES (titre) TABLESPACE TS_BIBLIO_INDEX;
CREATE INDEX IDX_LIVRES_AUTEUR ON LIVRES (auteur) TABLESPACE TS_BIBLIO_INDEX;

CREATE TABLE ETUDIANTS
(
    id_etudiant      NUMBER PRIMARY KEY,
    matricule        VARCHAR2(20) UNIQUE  NOT NULL,
    nom              VARCHAR2(50)         NOT NULL,
    prenom           VARCHAR2(50)         NOT NULL,
    email            VARCHAR2(100) UNIQUE NOT NULL,
    telephone        VARCHAR2(20),
    date_inscription DATE         DEFAULT SYSDATE,
    statut           VARCHAR2(20) DEFAULT 'ACTIF'
        CHECK (statut IN ('ACTIF', 'INACTIF', 'SUSPENDU'))
) TABLESPACE TS_BIBLIO_DATA;

CREATE TABLE EMPRUNTS
(
    id_emprunt            NUMBER PRIMARY KEY,
    id_etudiant           NUMBER                       NOT NULL,
    id_livre              NUMBER                       NOT NULL,
    date_emprunt          DATE         DEFAULT SYSDATE NOT NULL,
    date_retour_prevue    DATE                         NOT NULL,
    date_retour_effective DATE,
    statut                VARCHAR2(20) DEFAULT 'EN_COURS'
        CHECK (statut IN ('EN_COURS', 'RETOURNE', 'EN_RETARD', 'PERDU')),
    amende                NUMBER       DEFAULT 0,
    CONSTRAINT fk_emp_etudiant FOREIGN KEY (id_etudiant)
        REFERENCES ETUDIANTS (id_etudiant),
    CONSTRAINT fk_emp_livre FOREIGN KEY (id_livre)
        REFERENCES LIVRES (id_livre)
) TABLESPACE TS_BIBLIO_DATA;

-- ============================================================
-- VUES
-- ============================================================

CREATE OR REPLACE VIEW V_LIVRES_DISPONIBLES AS
SELECT id_livre, titre, auteur, isbn, nb_exemplaires_disponibles
FROM LIVRES
WHERE nb_exemplaires_disponibles > 0
  AND statut = 'DISPONIBLE';

CREATE OR REPLACE VIEW V_HISTORIQUE_EMPRUNTS_ETUDIANT AS
SELECT e.id_etudiant,
       e.nom || ' ' || e.prenom AS etudiant,
       l.titre,
       emp.date_emprunt,
       emp.date_retour_prevue,
       emp.date_retour_effective,
       emp.statut,
       emp.amende
FROM EMPRUNTS emp
         JOIN ETUDIANTS e ON emp.id_etudiant = e.id_etudiant
         JOIN LIVRES l ON emp.id_livre = l.id_livre;

-- ============================================================
-- TRIGGERS
-- ============================================================

CREATE OR REPLACE TRIGGER TRG_UPDATE_EXEMPLAIRES
    AFTER INSERT OR UPDATE OR DELETE
    ON EMPRUNTS
    FOR EACH ROW
BEGIN
    IF INSERTING THEN
        UPDATE LIVRES
        SET nb_exemplaires_disponibles = nb_exemplaires_disponibles - 1,
            statut                     = CASE
                                             WHEN nb_exemplaires_disponibles - 1 = 0
                                                 THEN 'EMPRUNTE'
                                             ELSE statut
                END
        WHERE id_livre = :NEW.id_livre;

    ELSIF UPDATING THEN
        IF :NEW.date_retour_effective IS NOT NULL
            AND :OLD.date_retour_effective IS NULL THEN
            UPDATE LIVRES
            SET nb_exemplaires_disponibles = nb_exemplaires_disponibles + 1,
                statut                     = 'DISPONIBLE'
            WHERE id_livre = :NEW.id_livre;
        END IF;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER TRG_CALCUL_AMENDE
    BEFORE UPDATE
    ON EMPRUNTS
    FOR EACH ROW
DECLARE
    jours_retard NUMBER;
BEGIN
    IF :NEW.date_retour_effective IS NOT NULL
        AND :OLD.date_retour_effective IS NULL THEN
        jours_retard := :NEW.date_retour_effective - :OLD.date_retour_prevue;
        IF jours_retard > 0 THEN
            :NEW.amende := jours_retard * 10;
            :NEW.statut := 'EN_RETARD';
        ELSE
            :NEW.statut := 'RETOURNE';
        END IF;
    END IF;
END;
/

-- ============================================================
-- DONNEES DE TEST
-- ============================================================

INSERT INTO LIVRES
VALUES (SEQ_LIVRE.NEXTVAL, 'Oracle Database', 'Jean Dupont', '9780001', 5, 5, SYSDATE, 'DISPONIBLE');
INSERT INTO LIVRES
VALUES (SEQ_LIVRE.NEXTVAL, 'SQL Avance', 'Marie Laurent', '9780002', 3, 3, SYSDATE, 'DISPONIBLE');

INSERT INTO ETUDIANTS
VALUES (SEQ_ETUDIANT.NEXTVAL, 'ETU2025001', 'SERVILUS', 'Bendy', 'bendy@student.edu.ht', NULL, SYSDATE, 'ACTIF');
INSERT INTO ETUDIANTS
VALUES (SEQ_ETUDIANT.NEXTVAL, 'ETU2025002', 'JEAN', 'Albikendy', 'albikendy@student.edu.ht', NULL, SYSDATE, 'ACTIF');

INSERT INTO EMPRUNTS
VALUES (SEQ_EMPRUNT.NEXTVAL, 1000, 1, SYSDATE, SYSDATE + 14, NULL, 'EN_COURS', 0);

COMMIT;


-- =============================================
-- Les test sur sqlPlus
-- =============================================
-- CONNECT ADMIN_BIBLIO/bsbs

SELECT id_livre, titre, nb_exemplaires_disponibles, statut
FROM LIVRES;

INSERT INTO EMPRUNTS(id_emprunt, id_etudiant, id_livre, date_emprunt, date_retour_prevue, date_retour_effective, statut, amende)
VALUES (SEQ_EMPRUNT.NEXTVAL, 1000, 1, SYSDATE, SYSDATE + 14, NULL, 'EN_COURS', 0);
SELECT id_livre, titre, nb_exemplaires_disponibles, statut
FROM LIVRES;


-- =====================================================
-- SCRIPT DE TESTS – BASE DE DONNÉES BIBLIOTHÈQUE dans sql plus
-- =====================================================
/*
PROMPT ================================
PROMPT 1. TEST DE CONNEXION DES UTILISATEURS
PROMPT ================================

PROMPT --- Connexion ADMIN_BIBLIO
CONN ADMIN_BIBLIO/bsbs

SHOW USER;

PROMPT --- Connexion GEST_LIBRAIRE
CONN GEST_LIBRAIRE/bsbs

SHOW USER;

PROMPT --- Connexion ETUDIANT_01
CONN ETUDIANT_01/bsbs

SHOW USER;

PROMPT ================================
PROMPT 2. TESTS D’ACCÈS NON AUTORISÉS
PROMPT ================================

PROMPT --- ETUDIANT_01 tente d'inserer dans LIVRES (doit echouer)
INSERT INTO LIVRES (id_livre, titre, auteur)
VALUES (999, 'Livre interdit', 'Test');

PROMPT --- ETUDIANT_01 tente de supprimer un étudiant (doit échouer)
DELETE FROM ETUDIANTS WHERE id_etudiant = 1000;

-- ANNULATION des erreurs
ROLLBACK;

PROMPT --- Connexion GEST_LIBRAIRE
CONN GEST_LIBRAIRE/bsbs

SHOW USER;

PROMPT --- Création d'une table de test (doit réussir tant que quota OK)
CREATE TABLE TEST_QUOTA (
                            id NUMBER,
                            description VARCHAR2(100)
) TABLESPACE TS_BIBLIO_DATA;

PROMPT --- Insertion de données
INSERT INTO TEST_QUOTA VALUES (1, 'Test quota');
COMMIT;

PROMPT --- Suppression de la table de test
DROP TABLE TEST_QUOTA;

PROMPT --- Consultation de l’historique des emprunts (autorisé)
SELECT * FROM V_HISTORIQUE_EMPRUNTS_ETUDIANT;

PROMPT ================================
PROMPT FIN DES TESTS
PROMPT ================================
*/

-- ============================================================
-- FIN DU SCRIPT
-- ============================================================