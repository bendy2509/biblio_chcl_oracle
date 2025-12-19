-- ============================================
-- Script complet pour la base de donnees Oracle
-- Bibliotheque du Campus Henry Christophe de Limonade
-- Connexion: system/password
-- Tous les mots de passe utilisateur: "bsbs"
-- ============================================

-- ============================================
-- CREATION DES TABLESPACES
-- ============================================

-- Tablespace pour les donnees
CREATE TABLESPACE TS_BIBLIO_DATA
    DATAFILE 'ts_biblio_data.dbf'
    SIZE 100M
    AUTOEXTEND ON NEXT 50M MAXSIZE 500M
    EXTENT MANAGEMENT LOCAL
    SEGMENT SPACE MANAGEMENT AUTO;

-- Tablespace pour les index
CREATE TABLESPACE TS_BIBLIO_INDEX
    DATAFILE 'ts_biblio_index.dbf'
    SIZE 50M
    AUTOEXTEND ON NEXT 25M MAXSIZE 250M
    EXTENT MANAGEMENT LOCAL
    SEGMENT SPACE MANAGEMENT AUTO;

-- Tablespace temporaire
CREATE TEMPORARY TABLESPACE TS_BIBLIO_TEMP
    TEMPFILE 'ts_biblio_temp.dbf'
    SIZE 50M
    AUTOEXTEND ON NEXT 25M MAXSIZE 200M
    EXTENT MANAGEMENT LOCAL;

-- ============================================
-- 2. CREATION DES PROFILS
-- ============================================

-- Profil pour les étudiants avec limitations
CREATE PROFILE PROFIL_ETUDIANT LIMIT
    SESSIONS_PER_USER 1
    IDLE_TIME 30
    PASSWORD_LIFE_TIME 180
    PASSWORD_REUSE_TIME 365
    PASSWORD_REUSE_MAX 5
    FAILED_LOGIN_ATTEMPTS 3
    PASSWORD_LOCK_TIME 1;

-- Profil pour l'administration sans restrictions majeures
CREATE PROFILE PROFIL_ADMIN LIMIT
    SESSIONS_PER_USER UNLIMITED
    IDLE_TIME UNLIMITED
    PASSWORD_LIFE_TIME UNLIMITED
    PASSWORD_REUSE_TIME UNLIMITED
    PASSWORD_REUSE_MAX UNLIMITED
    FAILED_LOGIN_ATTEMPTS UNLIMITED
    PASSWORD_LOCK_TIME UNLIMITED;

-- ============================================
-- 3. CREATION DES UTILISATEURS
-- ============================================

-- Administrateur de la base
CREATE USER ADMIN_BIBLIO IDENTIFIED BY bsbs
    DEFAULT TABLESPACE TS_BIBLIO_DATA
    TEMPORARY TABLESPACE TS_BIBLIO_TEMP
    QUOTA UNLIMITED ON TS_BIBLIO_DATA
    QUOTA UNLIMITED ON TS_BIBLIO_INDEX
    PROFILE PROFIL_ADMIN;

-- Gestionnaire de la bibliothèque
CREATE USER GEST_LIBRAIRE IDENTIFIED BY bsbs
    DEFAULT TABLESPACE TS_BIBLIO_DATA
    TEMPORARY TABLESPACE TS_BIBLIO_TEMP
    QUOTA 200M ON TS_BIBLIO_DATA
    QUOTA 100M ON TS_BIBLIO_INDEX
    PROFILE PROFIL_ADMIN;

-- Etudiants (avec quota limité)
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

-- ============================================
-- 4. ATTRIBUTION DES PRIVILEGES
-- ============================================

-- Privileges pour ADMIN_BIBLIO (tous les droits)
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW,
    CREATE SEQUENCE, CREATE PROCEDURE, CREATE TRIGGER,
    CREATE ANY INDEX, ALTER ANY TABLE, DROP ANY TABLE,
    INSERT ANY TABLE, UPDATE ANY TABLE, DELETE ANY TABLE,
    SELECT ANY TABLE TO ADMIN_BIBLIO WITH ADMIN OPTION;

-- Rôle pour le gestionnaire
CREATE ROLE ROLE_GESTIONNAIRE;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW,
    CREATE SEQUENCE, INSERT ANY TABLE, UPDATE ANY TABLE,
    DELETE ANY TABLE, SELECT ANY TABLE TO ROLE_GESTIONNAIRE;

-- Attribution du rôle au gestionnaire
GRANT ROLE_GESTIONNAIRE TO GEST_LIBRAIRE;

-- Rôle pour les étudiants
CREATE ROLE ROLE_ETUDIANT;
GRANT CREATE SESSION TO ROLE_ETUDIANT;

-- Attribution du rôle aux étudiants
GRANT ROLE_ETUDIANT TO ETUDIANT_01;
GRANT ROLE_ETUDIANT TO ETUDIANT_02;

-- ============================================
-- 5. CREATION DES OBJETS DE BASE DE DONNEES
-- ============================================

-- Connexion en tant qu'ADMIN_BIBLIO pour créer les tables
-- Dans sqlPlus on peut se conecter avec la commande:
-- CONN ADMIN_BIBLIO/bsbs;

-- Sequence pour les livres
CREATE SEQUENCE SEQ_LIVRE
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- Sequence pour les étudiants
CREATE SEQUENCE SEQ_ETUDIANT
    START WITH 1000
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- Sequence pour les emprunts
CREATE SEQUENCE SEQ_EMPRUNT
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

-- Table LIVRES
CREATE TABLE LIVRES
(
    id_livre                   NUMBER PRIMARY KEY,
    titre                      VARCHAR2(200) NOT NULL,
    auteur                     VARCHAR2(100) NOT NULL,
    isbn                       VARCHAR2(20),
    nb_exemplaires             NUMBER       DEFAULT 1,
    nb_exemplaires_disponibles NUMBER       DEFAULT 1,
    date_acquisition           DATE         DEFAULT SYSDATE,
    statut                     VARCHAR2(20) DEFAULT 'DISPONIBLE' CHECK (statut IN ('DISPONIBLE', 'EMPRUNTE', 'EN_REPARATION', 'PERDU'))
) TABLESPACE TS_BIBLIO_DATA;

-- Index sur la table LIVRES
CREATE INDEX idx_livres_titre ON LIVRES (titre) TABLESPACE TS_BIBLIO_INDEX;
CREATE INDEX idx_livres_auteur ON LIVRES (auteur) TABLESPACE TS_BIBLIO_INDEX;

-- Table ETUDIANTS
CREATE TABLE ETUDIANTS
(
    id_etudiant      NUMBER PRIMARY KEY,
    matricule        VARCHAR2(20) UNIQUE  NOT NULL,
    nom              VARCHAR2(50)         NOT NULL,
    prenom           VARCHAR2(50)         NOT NULL,
    email            VARCHAR2(100) UNIQUE NOT NULL,
    telephone        VARCHAR2(20),
    date_inscription DATE         DEFAULT SYSDATE,
    statut           VARCHAR2(20) DEFAULT 'ACTIF' CHECK (statut IN ('ACTIF', 'INACTIF', 'SUSPENDU'))
) TABLESPACE TS_BIBLIO_DATA;

-- Index sur la table ETUDIANTS
CREATE INDEX idx_etudiants_nom ON ETUDIANTS (nom) TABLESPACE TS_BIBLIO_INDEX;


-- Table EMPRUNTS
CREATE TABLE EMPRUNTS
(
    id_emprunt            NUMBER PRIMARY KEY,
    id_etudiant           NUMBER                       NOT NULL,
    id_livre              NUMBER                       NOT NULL,
    date_emprunt          DATE         DEFAULT SYSDATE NOT NULL,
    date_retour_prevue    DATE                         NOT NULL,
    date_retour_effective DATE,
    statut                VARCHAR2(20) DEFAULT 'EN_COURS' CHECK (statut IN ('EN_COURS', 'RETOURNE', 'EN_RETARD', 'PERDU')),
    amende                NUMBER       DEFAULT 0,

    CONSTRAINT fk_emprunt_etudiant FOREIGN KEY (id_etudiant)
        REFERENCES ETUDIANTS (id_etudiant) ON DELETE CASCADE,
    CONSTRAINT fk_emprunt_livre FOREIGN KEY (id_livre)
        REFERENCES LIVRES (id_livre) ON DELETE CASCADE
) TABLESPACE TS_BIBLIO_DATA;

-- Index sur la table EMPRUNTS
CREATE INDEX idx_emprunts_etudiant ON EMPRUNTS (id_etudiant) TABLESPACE TS_BIBLIO_INDEX;
CREATE INDEX idx_emprunts_livre ON EMPRUNTS (id_livre) TABLESPACE TS_BIBLIO_INDEX;
CREATE INDEX idx_emprunts_dates ON EMPRUNTS (date_emprunt, date_retour_prevue) TABLESPACE TS_BIBLIO_INDEX;

-- ============================================
-- 6. CREATION DES VUES
-- ============================================

-- Vue des livres disponibles
CREATE OR REPLACE VIEW V_LIVRES_DISPONIBLES AS
SELECT id_livre,
       titre,
       auteur,
       isbn,
       nb_exemplaires_disponibles,
       date_acquisition
FROM LIVRES
WHERE nb_exemplaires_disponibles > 0
  AND statut = 'DISPONIBLE'
ORDER BY titre;

-- Vue historique des emprunts par étudiant
CREATE OR REPLACE VIEW V_HISTORIQUE_EMPRUNTS_ETUDIANT AS
SELECT etu.id_etudiant,
       etu.nom || ' ' || etu.prenom AS etudiant,
       l.titre,
       l.auteur,
       emp.date_emprunt,
       emp.date_retour_prevue,
       emp.date_retour_effective,
       emp.statut                   as statut_emprunt,
       CASE
           WHEN emp.date_retour_effective IS NULL AND emp.date_retour_prevue < SYSDATE
               THEN SYSDATE - emp.date_retour_prevue
           ELSE 0
           END                      AS jours_retard
FROM EMPRUNTS emp
         JOIN ETUDIANTS etu ON emp.id_etudiant = etu.id_etudiant
         JOIN LIVRES l ON emp.id_livre = l.id_livre
ORDER BY emp.date_emprunt DESC;

-- ============================================
-- 7. PROCEDURES ET TRIGGERS
-- ============================================

-- Trigger pour mettre à jour le nombre d'exemplaires disponibles
CREATE OR REPLACE TRIGGER TRG_UPDATE_EXEMPLAIRES
    AFTER INSERT OR UPDATE OR DELETE
    ON EMPRUNTS
    FOR EACH ROW
BEGIN
    IF INSERTING THEN
        -- Diminue le nombre d'exemplaires disponibles
        UPDATE LIVRES
        SET nb_exemplaires_disponibles = nb_exemplaires_disponibles - 1
        WHERE id_livre = :NEW.id_livre;

        -- Marque le livre comme emprunte si plus d'exemplaires disponibles
        UPDATE LIVRES
        SET statut = 'EMPRUNTE'
        WHERE id_livre = :NEW.id_livre
          AND nb_exemplaires_disponibles = 0;

    ELSIF UPDATING THEN
        IF :NEW.date_retour_effective IS NOT NULL AND :OLD.date_retour_effective IS NULL THEN
            -- Augmente le nombre d'exemplaires disponibles lors du retour
            UPDATE LIVRES
            SET nb_exemplaires_disponibles = nb_exemplaires_disponibles + 1
            WHERE id_livre = :NEW.id_livre;

            -- Met a jour le statut du livre
            UPDATE LIVRES
            SET statut = 'DISPONIBLE'
            WHERE id_livre = :NEW.id_livre;
        END IF;

    ELSIF DELETING THEN
        -- Restaure le nombre d'exemplaires disponibles
        UPDATE LIVRES
        SET nb_exemplaires_disponibles = nb_exemplaires_disponibles + 1
        WHERE id_livre = :OLD.id_livre;
    END IF;
END;
/

-- Trigger pour calculer l'amende en cas de retard
CREATE OR REPLACE TRIGGER TRG_CALCUL_AMENDE
    BEFORE UPDATE
    ON EMPRUNTS
    FOR EACH ROW
BEGIN
    IF :NEW.date_retour_effective IS NOT NULL AND :OLD.date_retour_effective IS NULL THEN
        -- Calcul du nombre de jours de retard
        DECLARE
            jours_retard    NUMBER;
            amende_calculee NUMBER := 0;
        BEGIN
            jours_retard := :NEW.date_retour_effective - :OLD.date_retour_prevue;

            IF jours_retard > 0 THEN
                -- 10 gourdes par jour de retard
                amende_calculee := jours_retard * 10;
                :NEW.amende := amende_calculee;
                :NEW.statut := 'EN_RETARD';
            ELSE
                :NEW.statut := 'RETOURNE';
            END IF;
        END;
    END IF;
END;
/

-- ============================================
-- 8. INSERTION DE DONNEES DE TEST
-- ============================================

-- Insertion de livres
INSERT INTO LIVRES (id_livre, titre, auteur, isbn, nb_exemplaires, nb_exemplaires_disponibles)
VALUES (SEQ_LIVRE.NEXTVAL, 'Introduction a Oracle Database', 'Jean Dupont', '978-1234567890', 5, 5);
INSERT INTO LIVRES (id_livre, titre, auteur, isbn, nb_exemplaires, nb_exemplaires_disponibles)
VALUES (SEQ_LIVRE.NEXTVAL, 'SQL pour les nuls', 'Marie Laurent', '978-0987654321', 3, 3);
INSERT INTO LIVRES (id_livre, titre, auteur, isbn, nb_exemplaires, nb_exemplaires_disponibles)
VALUES (SEQ_LIVRE.NEXTVAL, 'Administration des bases de donnees', 'Pierre Martin', '978-1122334455', 2, 2);

-- Insertion d'etudiants
INSERT INTO ETUDIANTS (id_etudiant, matricule, nom, prenom, email)
VALUES (SEQ_ETUDIANT.NEXTVAL, 'ETU2025001', 'SERVILUS', 'Bendy', 'bendy.servilus@student.edu.ht');
INSERT INTO ETUDIANTS (id_etudiant, matricule, nom, prenom, email)
VALUES (SEQ_ETUDIANT.NEXTVAL, 'ETU2025002', 'JEAN', 'Albikendy', 'jean.albikendy@student.edu.ht');
INSERT INTO ETUDIANTS (id_etudiant, matricule, nom, prenom, email)
VALUES (SEQ_ETUDIANT.NEXTVAL, 'ETU2025003', 'MORISSET', 'Nherlyse', 'nherlyse.morisset@student.edu.ht');

-- Insertion d'emprunts
INSERT INTO EMPRUNTS (id_emprunt, id_etudiant, id_livre, date_retour_prevue)
VALUES (SEQ_EMPRUNT.NEXTVAL, 1000, 1, SYSDATE + 14);
INSERT INTO EMPRUNTS (id_emprunt, id_etudiant, id_livre, date_retour_prevue)
VALUES (SEQ_EMPRUNT.NEXTVAL, 1002, 2, SYSDATE + 7);
INSERT INTO EMPRUNTS (id_emprunt, id_etudiant, id_livre, date_retour_prevue)
VALUES (SEQ_EMPRUNT.NEXTVAL, 1002, 3, SYSDATE + 21);

COMMIT;

-- ============================================
-- 9. ATTRIBUTION DES PRIVILEGES SUR LES OBJETS
-- ============================================

-- Privileges pour GEST_LIBRAIRE sur les tables
GRANT SELECT, INSERT, UPDATE, DELETE ON LIVRES TO GEST_LIBRAIRE;
GRANT SELECT, INSERT, UPDATE, DELETE ON ETUDIANTS TO GEST_LIBRAIRE;
GRANT SELECT, INSERT, UPDATE, DELETE ON EMPRUNTS TO GEST_LIBRAIRE;

-- Privileges sur les sequences
GRANT SELECT, ALTER ON SEQ_LIVRE TO GEST_LIBRAIRE;
GRANT SELECT, ALTER ON SEQ_ETUDIANT TO GEST_LIBRAIRE;
GRANT SELECT, ALTER ON SEQ_EMPRUNT TO GEST_LIBRAIRE;

-- Privileges sur les vues
GRANT SELECT ON V_LIVRES_DISPONIBLES TO GEST_LIBRAIRE;
GRANT SELECT ON V_HISTORIQUE_EMPRUNTS_ETUDIANT TO GEST_LIBRAIRE;

-- Privileges pour ETUDIANT_01 (lecture seulement)
GRANT SELECT ON V_LIVRES_DISPONIBLES TO ETUDIANT_01;
GRANT SELECT ON V_HISTORIQUE_EMPRUNTS_ETUDIANT TO ETUDIANT_01;

-- Privileges pour ETUDIANT_02 (lecture seulement)
GRANT SELECT ON V_LIVRES_DISPONIBLES TO ETUDIANT_02;
GRANT SELECT ON V_HISTORIQUE_EMPRUNTS_ETUDIANT TO ETUDIANT_02;

-- ============================================
-- 12. AUDIT DES CONNEXIONS (OPTIONNEL)
-- ============================================

-- Activation de l'audit pour les connexions
AUDIT CREATE SESSION BY ACCESS;

-- Vue pour consulter les logs d'audit
CREATE OR REPLACE VIEW V_AUDIT_CONNEXIONS AS
SELECT username, action_name, timestamp, priv_used, returncode
FROM dba_audit_trail
WHERE action_name = 'LOGON'
   OR action_name = 'LOGOFF'
ORDER BY timestamp DESC;

-- ============================================
-- 14. SAUVEGARDE DES CONFIGURATIONS
-- ============================================

-- Creation d'une vue de synthese
CREATE OR REPLACE VIEW V_SYNTHESE_CONFIG AS
SELECT 'TABLESPACES' as categorie, tablespace_name, file_name, bytes / 1024 / 1024 as size_mb
FROM dba_data_files
WHERE tablespace_name LIKE 'TS_BIBLIO%'
UNION ALL
SELECT 'UTILISATEURS' as categorie, username, profile, NULL
FROM dba_users
WHERE username IN ('ADMIN_BIBLIO', 'GEST_LIBRAIRE', 'ETUDIANT_01', 'ETUDIANT_02')
UNION ALL
SELECT 'TABLES' as categorie, table_name, tablespace_name, num_rows
FROM user_tables
WHERE tablespace_name = 'TS_BIBLIO_DATA';
