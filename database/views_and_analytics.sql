USE promptvault;

-- ============================================================================
-- 1. SQL VIEWS (CREATE OR REPLACE VIEW)
-- ============================================================================

-- View 1: Complete prompt details joined with category name and favorite status
CREATE OR REPLACE VIEW vw_prompt_details AS
SELECT
    p.prompt_id,
    p.title,
    p.content,
    p.category_id,
    c.category_name,
    p.prompt_type,
    p.ai_tool,
    p.is_featured,
    CASE WHEN f.favorite_id IS NOT NULL THEN TRUE ELSE FALSE END AS is_favorited,
    p.created_at,
    p.updated_at
FROM Prompts p
INNER JOIN Categories c ON p.category_id = c.category_id
LEFT JOIN Favorites f ON p.prompt_id = f.prompt_id;

-- View 2: Aggregated prompt statistics per category
CREATE OR REPLACE VIEW vw_category_summary AS
SELECT
    c.category_id,
    c.category_name,
    COUNT(p.prompt_id) AS total_prompts,
    SUM(CASE WHEN p.is_featured = TRUE THEN 1 ELSE 0 END) AS featured_prompts
FROM Categories c
LEFT JOIN Prompts p ON c.category_id = p.category_id
GROUP BY c.category_id, c.category_name;

-- View 3: Aggregated prompt distribution by AI tool
CREATE OR REPLACE VIEW vw_ai_tool_usage AS
SELECT
    ai_tool,
    COUNT(*) AS total_prompts,
    SUM(CASE WHEN is_featured = TRUE THEN 1 ELSE 0 END) AS featured_prompts
FROM Prompts
GROUP BY ai_tool;


-- ============================================================================
-- 2. ANALYTICAL QUERIES (Aggregations, Joins, Subqueries & Views)
-- ============================================================================

-- A. Query a View: Prompts per category sorted by highest count
SELECT * FROM vw_category_summary ORDER BY total_prompts DESC;

-- B. Aggregation + Subquery (HAVING): Categories with above-average prompt count
SELECT
    c.category_name,
    COUNT(p.prompt_id) AS prompt_count
FROM Categories c
LEFT JOIN Prompts p ON c.category_id = p.category_id
GROUP BY c.category_id, c.category_name
HAVING COUNT(p.prompt_id) >= (
    SELECT AVG(cat_counts.cnt)
    FROM (
        SELECT COUNT(*) AS cnt
        FROM Prompts
        GROUP BY category_id
    ) AS cat_counts
);

-- C. Subquery (IN): Find all prompts that are currently favorited
SELECT prompt_id, title, ai_tool
FROM Prompts
WHERE prompt_id IN (SELECT prompt_id FROM Favorites);

-- D. Join + Aggregation: Most frequently used tags across prompts
SELECT
    t.tag_name,
    COUNT(pt.prompt_id) AS usage_count
FROM Tags t
LEFT JOIN Prompt_Tags pt ON t.tag_id = pt.tag_id
GROUP BY t.tag_id, t.tag_name
ORDER BY usage_count DESC;

-- E. Subquery (NOT EXISTS): Prompts that do not have any tags assigned yet
SELECT p.prompt_id, p.title
FROM Prompts p
WHERE NOT EXISTS (
    SELECT 1
    FROM Prompt_Tags pt
    WHERE pt.prompt_id = p.prompt_id
);
