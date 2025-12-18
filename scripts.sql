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

SELECT file_name
FROM dba_data_files
WHERE tablespace_name = 'TS_BIBLIO_DATA';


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
CONNECT ADMIN_BIBLIO/bsbs;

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
CREATE TABLE LIVRES (
                        id_livre NUMBER PRIMARY KEY,
                        titre VARCHAR2(200) NOT NULL,
                        auteur VARCHAR2(100) NOT NULL,
                        isbn VARCHAR2(20),
                        nb_exemplaires NUMBER DEFAULT 1,
                        nb_exemplaires_disponibles NUMBER DEFAULT 1,
                        date_acquisition DATE DEFAULT SYSDATE,
                        statut VARCHAR2(20) DEFAULT 'DISPONIBLE' CHECK (statut IN ('DISPONIBLE', 'EMPRUNTE', 'EN_REPARATION', 'PERDU'))
) TABLESPACE TS_BIBLIO_DATA;

-- Index sur la table LIVRES
CREATE INDEX idx_livres_titre ON LIVRES(titre) TABLESPACE TS_BIBLIO_INDEX;
CREATE INDEX idx_livres_auteur ON LIVRES(auteur) TABLESPACE TS_BIBLIO_INDEX;

-- Table ETUDIANTS
CREATE TABLE ETUDIANTS (
                           id_etudiant NUMBER PRIMARY KEY,
                           matricule VARCHAR2(20) UNIQUE NOT NULL,
                           nom VARCHAR2(50) NOT NULL,
                           prenom VARCHAR2(50) NOT NULL,
                           email VARCHAR2(100) UNIQUE NOT NULL,
                           telephone VARCHAR2(20),
                           date_inscription DATE DEFAULT SYSDATE,
                           statut VARCHAR2(20) DEFAULT 'ACTIF' CHECK (statut IN ('ACTIF', 'INACTIF', 'SUSPENDU'))
) TABLESPACE TS_BIBLIO_DATA;

-- Index sur la table ETUDIANTS
CREATE INDEX idx_etudiants_nom ON ETUDIANTS(nom) TABLESPACE TS_BIBLIO_INDEX;

-- Table EMPRUNTS
CREATE TABLE EMPRUNTS (
                          id_emprunt NUMBER PRIMARY KEY,
                          id_etudiant NUMBER NOT NULL,
                          id_livre NUMBER NOT NULL,
                          date_emprunt DATE DEFAULT SYSDATE NOT NULL,
                          date_retour_prevue DATE NOT NULL,
                          date_retour_effective DATE,
                          statut VARCHAR2(20) DEFAULT 'EN_COURS' CHECK (statut IN ('EN_COURS', 'RETOURNE', 'EN_RETARD', 'PERDU')),
                          amende NUMBER DEFAULT 0,

                          CONSTRAINT fk_emprunt_etudiant FOREIGN KEY (id_etudiant)
                              REFERENCES ETUDIANTS(id_etudiant) ON DELETE CASCADE,
                          CONSTRAINT fk_emprunt_livre FOREIGN KEY (id_livre)
                              REFERENCES LIVRES(id_livre) ON DELETE CASCADE
) TABLESPACE TS_BIBLIO_DATA;

-- Index sur la table EMPRUNTS
CREATE INDEX idx_emprunts_etudiant ON EMPRUNTS(id_etudiant) TABLESPACE TS_BIBLIO_INDEX;
CREATE INDEX idx_emprunts_livre ON EMPRUNTS(id_livre) TABLESPACE TS_BIBLIO_INDEX;
CREATE INDEX idx_emprunts_dates ON EMPRUNTS(date_emprunt, date_retour_prevue) TABLESPACE TS_BIBLIO_INDEX;

-- Table PERSONNEL (optionnelle mais utile)
CREATE TABLE PERSONNEL (
                           id_personnel NUMBER PRIMARY KEY,
                           nom VARCHAR2(50) NOT NULL,
                           prenom VARCHAR2(50) NOT NULL,
                           fonction VARCHAR2(50) NOT NULL,
                           email VARCHAR2(100) UNIQUE NOT NULL,
                           date_embauche DATE DEFAULT SYSDATE
) TABLESPACE TS_BIBLIO_DATA;

-- Sequence pour le personnel
CREATE SEQUENCE SEQ_PERSONNEL
    START WITH 1
    INCREMENT BY 1
    NOCACHE
NOCYCLE;

-- ============================================
-- 6. CREATION DES VUES
-- ============================================

-- Vue des livres disponibles
CREATE OR REPLACE VIEW V_LIVRES_DISPONIBLES AS
SELECT
    id_livre,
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
SELECT
    e.id_etudiant,
    etu.nom || ' ' || etu.prenom AS etudiant,
    l.titre,
    l.auteur,
    emp.date_emprunt,
    emp.date_retour_prevue,
    emp.date_retour_effective,
    emp.statut as statut_emprunt,
    CASE
        WHEN emp.date_retour_effective IS NULL AND emp.date_retour_prevue < SYSDATE
            THEN SYSDATE - emp.date_retour_prevue
        ELSE 0
        END AS jours_retard
FROM EMPRUNTS emp
         JOIN ETUDIANTS etu ON emp.id_etudiant = etu.id_etudiant
         JOIN LIVRES l ON emp.id_livre = l.id_livre
ORDER BY emp.date_emprunt DESC;

-- Vue statistiques des emprunts
CREATE OR REPLACE VIEW V_STATISTIQUES_EMPRUNTS AS
SELECT
    TRUNC(date_emprunt, 'MONTH') AS mois,
    COUNT(*) AS total_emprunts,
    COUNT(CASE WHEN statut = 'RETOURNE' THEN 1 END) AS retournes,
    COUNT(CASE WHEN statut = 'EN_RETARD' THEN 1 END) AS en_retard,
    SUM(amende) AS total_amendes
FROM EMPRUNTS
GROUP BY TRUNC(date_emprunt, 'MONTH')
ORDER BY mois DESC;

-- ============================================
-- 7. PROCEDURES ET TRIGGERS
-- ============================================

-- Trigger pour mettre à jour le nombre d'exemplaires disponibles
CREATE OR REPLACE TRIGGER TRG_UPDATE_EXEMPLAIRES
AFTER INSERT OR UPDATE OR DELETE ON EMPRUNTS
    FOR EACH ROW
BEGIN
    IF INSERTING THEN
        -- Diminue le nombre d'exemplaires disponibles
UPDATE LIVRES
SET nb_exemplaires_disponibles = nb_exemplaires_disponibles - 1
WHERE id_livre = :NEW.id_livre;

-- Marque le livre comme emprunté si plus d'exemplaires disponibles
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

-- Met à jour le statut du livre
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
BEFORE UPDATE ON EMPRUNTS
                  FOR EACH ROW
BEGIN
    IF :NEW.date_retour_effective IS NOT NULL AND :OLD.date_retour_effective IS NULL THEN
        -- Calcul du nombre de jours de retard
        DECLARE
jours_retard NUMBER;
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
INSERT INTO LIVRES (id_livre, titre, auteur, isbn, nb_exemplaires, nb_exemplaires_disponibles) VALUES
(SEQ_LIVRE.NEXTVAL, 'Introduction a Oracle Database', 'Jean Dupont', '978-1234567890', 5, 5);
INSERT INTO LIVRES (id_livre, titre, auteur, isbn, nb_exemplaires, nb_exemplaires_disponibles) VALUES
    (SEQ_LIVRE.NEXTVAL, 'SQL pour les nuls', 'Marie Laurent', '978-0987654321', 3, 3);
INSERT INTO LIVRES (id_livre, titre, auteur, isbn, nb_exemplaires, nb_exemplaires_disponibles) VALUES
    (SEQ_LIVRE.NEXTVAL, 'Administration des bases de donnees', 'Pierre Martin', '978-1122334455', 2, 2);

-- Insertion d'etudiants
INSERT INTO ETUDIANTS (id_etudiant, matricule, nom, prenom, email) VALUES
    (SEQ_ETUDIANT.NEXTVAL, 'ETU2024001', 'Jean', 'Baptiste', 'jean.baptiste@campus.edu');
INSERT INTO ETUDIANTS (id_etudiant, matricule, nom, prenom, email) VALUES
    (SEQ_ETUDIANT.NEXTVAL, 'ETU2024002', 'Marie', 'Claire', 'marie.claire@campus.edu');
INSERT INTO ETUDIANTS (id_etudiant, matricule, nom, prenom, email) VALUES
    (SEQ_ETUDIANT.NEXTVAL, 'ETU2024003', 'Paul', 'Henry', 'paul.henry@campus.edu');

-- Insertion de personnel
INSERT INTO PERSONNEL (id_personnel, nom, prenom, fonction, email) VALUES
    (SEQ_PERSONNEL.NEXTVAL, 'Durand', 'Sophie', 'Bibliothecaire', 'sophie.durand@campus.edu');
INSERT INTO PERSONNEL (id_personnel, nom, prenom, fonction, email) VALUES
    (SEQ_PERSONNEL.NEXTVAL, 'Leroy', 'Thomas', 'Assistant', 'thomas.leroy@campus.edu');

COMMIT;

-- ============================================
-- 9. ATTRIBUTION DES PRIVILEGES SUR LES OBJETS
-- ============================================

-- Privileges pour GEST_LIBRAIRE sur les tables
GRANT SELECT, INSERT, UPDATE, DELETE ON LIVRES TO GEST_LIBRAIRE;
GRANT SELECT, INSERT, UPDATE, DELETE ON ETUDIANTS TO GEST_LIBRAIRE;
GRANT SELECT, INSERT, UPDATE, DELETE ON EMPRUNTS TO GEST_LIBRAIRE;
GRANT SELECT, INSERT, UPDATE, DELETE ON PERSONNEL TO GEST_LIBRAIRE;

-- Privileges sur les sequences
GRANT SELECT, ALTER ON SEQ_LIVRE TO GEST_LIBRAIRE;
GRANT SELECT, ALTER ON SEQ_ETUDIANT TO GEST_LIBRAIRE;
GRANT SELECT, ALTER ON SEQ_EMPRUNT TO GEST_LIBRAIRE;
GRANT SELECT, ALTER ON SEQ_PERSONNEL TO GEST_LIBRAIRE;

-- Privileges sur les vues
GRANT SELECT ON V_LIVRES_DISPONIBLES TO GEST_LIBRAIRE;
GRANT SELECT ON V_HISTORIQUE_EMPRUNTS_ETUDIANT TO GEST_LIBRAIRE;
GRANT SELECT ON V_STATISTIQUES_EMPRUNTS TO GEST_LIBRAIRE;

-- Privileges pour ETUDIANT_01 (lecture seulement)
GRANT SELECT ON V_LIVRES_DISPONIBLES TO ETUDIANT_01;
GRANT SELECT ON V_HISTORIQUE_EMPRUNTS_ETUDIANT TO ETUDIANT_01;

-- Privileges pour ETUDIANT_02 (lecture seulement)
GRANT SELECT ON V_LIVRES_DISPONIBLES TO ETUDIANT_02;
GRANT SELECT ON V_HISTORIQUE_EMPRUNTS_ETUDIANT TO ETUDIANT_02;

-- ============================================
-- 10. PROCEDURE DE TEST DES CONNEXIONS
-- ============================================

CREATE OR REPLACE PROCEDURE TEST_CONNEXIONS IS
    v_result VARCHAR2(100);
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== TEST DES CONNEXIONS ===');

    -- Test avec GEST_LIBRAIRE
BEGIN
EXECUTE IMMEDIATE 'CONNECT GEST_LIBRAIRE/bsbs';
v_result := 'GEST_LIBRAIRE: Connexion reussie';
EXCEPTION
        WHEN OTHERS THEN
            v_result := 'GEST_LIBRAIRE: Echec connexion - ' || SQLERRM;
END;
    DBMS_OUTPUT.PUT_LINE(v_result);

    -- Test avec ETUDIANT_01
BEGIN
EXECUTE IMMEDIATE 'CONNECT ETUDIANT_01/bsbs';
v_result := 'ETUDIANT_01: Connexion reussie';
EXCEPTION
        WHEN OTHERS THEN
            v_result := 'ETUDIANT_01: Echec connexion - ' || SQLERRM;
END;
    DBMS_OUTPUT.PUT_LINE(v_result);

    -- Test des privileges
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== TEST DES PRIVILEGES ===');

    -- Test insertion par ETUDIANT_01 (doit echouer)
BEGIN
EXECUTE IMMEDIATE 'INSERT INTO ADMIN_BIBLIO.LIVRES VALUES (999, ''Test'', ''Auteur'', ''ISBN'', 1, 1, SYSDATE, ''DISPONIBLE'')';
v_result := 'ETUDIANT_01: Insertion reussie (ERREUR - non autorise)';
EXCEPTION
        WHEN OTHERS THEN
            v_result := 'ETUDIANT_01: Insertion bloquee (CORRECT)';
END;
    DBMS_OUTPUT.PUT_LINE(v_result);

    -- Test selection par ETUDIANT_01 (doit reussir)
BEGIN
EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ADMIN_BIBLIO.V_LIVRES_DISPONIBLES';
v_result := 'ETUDIANT_01: Lecture vue reussie (CORRECT)';
EXCEPTION
        WHEN OTHERS THEN
            v_result := 'ETUDIANT_01: Lecture vue bloquee (ERREUR)';
END;
    DBMS_OUTPUT.PUT_LINE(v_result);

END TEST_CONNEXIONS;
/

-- ============================================
-- 11. VERIFICATION DES QUOTAS ET ESPACE
-- ============================================

CREATE OR REPLACE PROCEDURE VERIFIER_QUOTAS IS
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== VERIFICATION DES QUOTAS ===');

FOR rec IN (
        SELECT username, tablespace_name, bytes/1024/1024 as MB_utilises, max_bytes/1024/1024 as MB_max
        FROM dba_ts_quotas
        WHERE username IN ('ADMIN_BIBLIO', 'GEST_LIBRAIRE', 'ETUDIANT_01', 'ETUDIANT_02')
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.username || ' - ' || rec.tablespace_name ||
                            ': ' || rec.MB_utilises || ' MB utilises / ' ||
                            rec.MB_max || ' MB max');
END LOOP;

    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== VERIFICATION DES PROFILS ===');

FOR rec IN (
        SELECT username, profile, account_status, lock_date, expiry_date
        FROM dba_users
        WHERE username IN ('ADMIN_BIBLIO', 'GEST_LIBRAIRE', 'ETUDIANT_01', 'ETUDIANT_02')
    ) LOOP
        DBMS_OUTPUT.PUT_LINE(rec.username || ' - Profil: ' || rec.profile ||
                            ' - Statut: ' || rec.account_status);
END LOOP;
END VERIFIER_QUOTAS;
/

-- ============================================
-- 12. AUDIT DES CONNEXIONS (OPTIONNEL)
-- ============================================

-- Activation de l'audit pour les connexions
AUDIT CREATE SESSION BY ACCESS;

-- Vue pour consulter les logs d'audit
CREATE OR REPLACE VIEW V_AUDIT_CONNEXIONS AS
SELECT username, action_name, timestamp, priv_used, returncode
FROM dba_audit_trail
WHERE action_name = 'LOGON' OR action_name = 'LOGOFF'
ORDER BY timestamp DESC;

-- ============================================
-- 13. EXECUTION DES TESTS
-- ============================================

SET SERVEROUTPUT ON;

-- Verification initiale
BEGIN
    VERIFIER_QUOTAS;
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== BASE DE DONNEES BIBLIOTHEQUE INSTALLEE AVEC SUCCES ===');
    DBMS_OUTPUT.PUT_LINE('Administrateur: ADMIN_BIBLIO/bsbs');
    DBMS_OUTPUT.PUT_LINE('Gestionnaire: GEST_LIBRAIRE/bsbs');
    DBMS_OUTPUT.PUT_LINE('Etudiants: ETUDIANT_01/bsbs, ETUDIANT_02/bsbs');
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('Pour tester les connexions, executer: EXEC TEST_CONNEXIONS;');
END;
/

-- ============================================
-- 14. SAUVEGARDE DES CONFIGURATIONS
-- ============================================

-- Creation d'une vue de synthese
CREATE OR REPLACE VIEW V_SYNTHESE_CONFIG AS
SELECT 'TABLESPACES' as categorie, tablespace_name, file_name, bytes/1024/1024 as size_mb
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

-- ============================================
-- FIN DU SCRIPT
-- ============================================

-- Instructions pour l'execution:
-- 1. Se connecter en tant que SYSTEM: CONNECT system/password
-- 2. Executer tout le script
-- 3. Pour tester: EXEC TEST_CONNEXIONS;
-- 4. Pour verifier: EXEC VERIFIER_QUOTAS;
-- 5. Pour voir la synthese: SELECT * FROM V_SYNTHESE_CONFIG;