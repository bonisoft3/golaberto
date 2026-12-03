SELECT CAST(result."id" AS VARCHAR) AS "id", CAST(result."revision" AS VARCHAR) AS "revision" FROM (SELECT id,revision FROM source_rating_request) result;
