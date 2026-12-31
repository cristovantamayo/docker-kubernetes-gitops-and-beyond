ALTER TABLE person
ADD COLUMN wikipedia_profile_url VARCHAR(255) DEFAULT 'https://pub.restapi.com.br/meus-cursos',
ADD COLUMN photo_url VARCHAR(255) DEFAULT 'https://raw.githubusercontent.com/leandrocgsi/docker_to_master/refs/heads/main/photos/00_some_person.jpg';